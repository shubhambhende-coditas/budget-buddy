#!/usr/bin/env bash
# check.sh — validates Budget Buddy and pending task implementations
set -e

PASS=0
FAIL=0
PORT=7331
BASE="http://localhost:$PORT"
SERVER_PID=""
TMP_DB="/tmp/budget_buddy_check_$$.db"

# Detect Python and package runner
if command -v uv >/dev/null 2>&1; then
  PY="uv run python"
  PIP_INSTALL="uv pip install --quiet -r requirements.txt"
  PYTEST="uv run python -m pytest"
else
  PY=""
  for _py in python3 python; do
    if command -v "$_py" >/dev/null 2>&1 && "$_py" -c "import sys; sys.exit(0 if sys.version_info>=(3,9) else 1)" 2>/dev/null; then
      PY="$_py"
      PIP_INSTALL="$_py -m pip install -q -r requirements.txt"
      PYTEST="$_py -m pytest"
      break
    fi
  done
fi

if [ -z "$PY" ]; then
  echo "ERROR: Python 3.9+ not found (tried uv, python3, python)"
  exit 1
fi

pass()    { echo "  [PASS] $1"; PASS=$((PASS + 1)); }
fail()    { echo "  [FAIL] $1"; FAIL=$((FAIL + 1)); }
section() { echo ""; echo "── $1"; }

cleanup() {
  kill "$SERVER_PID" 2>/dev/null || true
  wait "$SERVER_PID" 2>/dev/null || true
  rm -f "$TMP_DB" "$TMP_DB.log"
}
trap cleanup EXIT

echo "Budget Buddy — Validation Script"
echo "════════════════════════════════════════════════════════"

# ── 1. File structure ────────────────────────────────────────────────────────
section "File Structure"
for f in app.py requirements.txt tests/test_app.py problem.md README.md check.sh; do
  if [ -f "$f" ]; then
    pass "Found: $f"
  else
    fail "Missing: $f"
  fi
done

# ── 2. Dependencies ──────────────────────────────────────────────────────────
section "Dependencies"
if $PIP_INSTALL 2>&1; then
  pass "Dependencies installed"
else
  echo "ERROR: dependency install failed — cannot continue"
  exit 1
fi

# ── 3. Unit tests ────────────────────────────────────────────────────────────
section "Unit Tests (pytest)"
if $PYTEST tests/ -q --tb=short 2>&1; then
  pass "All unit tests pass"
else
  fail "One or more unit tests failed"
fi

# ── 4. Start server ──────────────────────────────────────────────────────────
section "Starting Server"
DB_PATH="$TMP_DB" PORT="$PORT" $PY app.py >"$TMP_DB.log" 2>&1 &
SERVER_PID=$!

READY=0
for i in $(seq 1 20); do
  if curl -sf "$BASE/health" >/dev/null 2>&1; then
    READY=1; break
  fi
  sleep 0.5
done

if [ "$READY" -eq 0 ]; then
  fail "Server did not start within 10s"
  cat "$TMP_DB.log"
  exit 1
fi
pass "Server is running on port $PORT"

# ── 5. Core API ──────────────────────────────────────────────────────────────
section "Core API"

if curl -sf "$BASE/health" | $PY -c "import sys,json; d=json.load(sys.stdin); assert d.get('status')=='ok'" 2>/dev/null; then
  pass "GET /health → {status: ok}"
else
  fail "GET /health → unexpected response"
fi

TODAY=$(date +%Y-%m-%d)
MONTH=$(date +%Y-%m)

# Add known test data: 2 food + 1 transport
R1=$(curl -sf -X POST "$BASE/expenses" -H "Content-Type: application/json" \
  -d "{\"description\":\"Coffee\",\"amount\":4.5,\"category\":\"food\",\"date\":\"$TODAY\"}")
R2=$(curl -sf -X POST "$BASE/expenses" -H "Content-Type: application/json" \
  -d "{\"description\":\"Lunch\",\"amount\":10.0,\"category\":\"food\",\"date\":\"$TODAY\"}")
R3=$(curl -sf -X POST "$BASE/expenses" -H "Content-Type: application/json" \
  -d "{\"description\":\"Bus ticket\",\"amount\":2.0,\"category\":\"transport\",\"date\":\"$TODAY\"}")

ID1=$(echo "$R1" | $PY -c "import sys,json; print(json.load(sys.stdin)['id'])" 2>/dev/null || echo "")
ID3=$(echo "$R3" | $PY -c "import sys,json; print(json.load(sys.stdin)['id'])" 2>/dev/null || echo "")

if [ -n "$ID1" ] && [ -n "$ID3" ]; then
  pass "POST /expenses → created 3 test expenses"
else
  fail "POST /expenses → failed to create test expenses"
fi

ALL=$(curl -sf "$BASE/expenses")
ALL_COUNT=$(echo "$ALL" | $PY -c "import sys,json; print(len(json.load(sys.stdin)))" 2>/dev/null || echo "0")
if [ "$ALL_COUNT" = "3" ]; then
  pass "GET /expenses → returns all 3 expenses"
else
  fail "GET /expenses → expected 3, got $ALL_COUNT"
fi

BAD_STATUS=$(curl -s -o /dev/null -w "%{http_code}" -X POST "$BASE/expenses" \
  -H "Content-Type: application/json" -d '{"description":"oops"}')
if [ "$BAD_STATUS" = "400" ]; then
  pass "POST /expenses with missing fields → 400"
else
  fail "POST /expenses with missing fields → expected 400, got $BAD_STATUS"
fi

# Delete one expense, verify 404 on repeat, then re-add for consistent task data
if [ -n "$ID3" ]; then
  DEL=$(curl -sf -X DELETE "$BASE/expenses/$ID3")
  if echo "$DEL" | $PY -c "import sys,json; d=json.load(sys.stdin); assert 'message' in d" 2>/dev/null; then
    pass "DELETE /expenses/$ID3 → 200 ok"
  else
    fail "DELETE /expenses/$ID3 → unexpected response"
  fi
  DEL2=$(curl -s -o /dev/null -w "%{http_code}" -X DELETE "$BASE/expenses/$ID3")
  if [ "$DEL2" = "404" ]; then
    pass "DELETE /expenses/$ID3 (repeat) → 404"
  else
    fail "DELETE already-deleted expense → expected 404, got $DEL2"
  fi
  # Re-add transport so task checks have all 3 expenses (food=14.5, transport=2.0, total=16.5)
  curl -sf -X POST "$BASE/expenses" -H "Content-Type: application/json" \
    -d "{\"description\":\"Bus ticket\",\"amount\":2.0,\"category\":\"transport\",\"date\":\"$TODAY\"}" >/dev/null
fi

# ── 6. Task 1: Category Filter ───────────────────────────────────────────────
section "Task 1 — Filter Expenses by Category  (GET /expenses?category=<name>)"

FOOD_RESP=$(curl -sf "$BASE/expenses?category=food" || echo "[]")
FOOD_COUNT=$(echo "$FOOD_RESP" | $PY -c "import sys,json; print(len(json.load(sys.stdin)))" 2>/dev/null || echo "err")
NON_FOOD=$(echo "$FOOD_RESP" | $PY -c "
import sys, json
items = json.load(sys.stdin)
bad = [i for i in items if i.get('category','').lower() != 'food']
print(len(bad))
" 2>/dev/null || echo "err")

if [ "$FOOD_COUNT" = "2" ] && [ "$NON_FOOD" = "0" ]; then
  pass "GET /expenses?category=food → 2 food-only expenses"
elif [ "$FOOD_COUNT" = "3" ]; then
  fail "GET /expenses?category=food → returned all 3 (filter not applied) — TASK 1 NOT IMPLEMENTED"
elif [ "$NON_FOOD" != "0" ] && [ "$NON_FOOD" != "err" ]; then
  fail "GET /expenses?category=food → non-food items in response (filter incorrect)"
else
  fail "GET /expenses?category=food → unexpected: count=$FOOD_COUNT non-food=$NON_FOOD — TASK 1 NOT IMPLEMENTED"
fi

TRANS_RESP=$(curl -sf "$BASE/expenses?category=transport" || echo "[]")
TRANS_COUNT=$(echo "$TRANS_RESP" | $PY -c "import sys,json; print(len(json.load(sys.stdin)))" 2>/dev/null || echo "err")
if [ "$TRANS_COUNT" = "1" ]; then
  pass "GET /expenses?category=transport → 1 transport expense"
elif [ "$TRANS_COUNT" = "3" ]; then
  fail "GET /expenses?category=transport → filter not applied"
else
  fail "GET /expenses?category=transport → expected 1, got $TRANS_COUNT — TASK 1 NOT IMPLEMENTED"
fi

# ── 7. Task 2: Spending Summary ──────────────────────────────────────────────
section "Task 2 — Spending Summary  (GET /summary)"

SUMMARY_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "$BASE/summary")
if [ "$SUMMARY_STATUS" = "200" ]; then
  SUMMARY=$(curl -sf "$BASE/summary")
  SUMMARY_CHECK=$(echo "$SUMMARY" | $PY -c "
import sys, json
d = json.load(sys.stdin)
errors = []
if not isinstance(d, dict):
    errors.append('response is not a JSON object')
else:
    if 'food' not in d:
        errors.append('missing food key')
    elif abs(d['food'] - 14.5) > 0.01:
        errors.append(f'food total {d[\"food\"]} != 14.5')
    if 'transport' not in d:
        errors.append('missing transport key')
    elif abs(d['transport'] - 2.0) > 0.01:
        errors.append(f'transport total {d[\"transport\"]} != 2.0')
print('OK' if not errors else 'FAIL: ' + '; '.join(errors))
" 2>/dev/null || echo "FAIL: could not parse response")
  if [ "$SUMMARY_CHECK" = "OK" ]; then
    pass "GET /summary → correct totals (food=14.5, transport=2.0)"
  else
    fail "GET /summary → $SUMMARY_CHECK"
  fi
else
  fail "GET /summary → HTTP $SUMMARY_STATUS (expected 200) — TASK 2 NOT IMPLEMENTED"
fi

# ── 8. Task 3: Monthly Report ────────────────────────────────────────────────
section "Task 3 — Monthly Report  (GET /report?month=YYYY-MM)"

REPORT_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "$BASE/report?month=$MONTH")
if [ "$REPORT_STATUS" = "200" ]; then
  REPORT=$(curl -sf "$BASE/report?month=$MONTH")
  REPORT_CHECK=$(echo "$REPORT" | $PY -c "
import sys, json
d = json.load(sys.stdin)
errors = []
if 'total' not in d:
    errors.append('missing total')
elif abs(d['total'] - 16.5) > 0.01:
    errors.append(f'total {d[\"total\"]} != 16.5')
if 'by_category' not in d:
    errors.append('missing by_category')
if 'month' not in d:
    errors.append('missing month field')
if 'count' not in d:
    errors.append('missing count field')
elif d['count'] != 3:
    errors.append(f'count {d[\"count\"]} != 3')
print('OK' if not errors else 'FAIL: ' + '; '.join(errors))
" 2>/dev/null || echo "FAIL: could not parse response")
  if [ "$REPORT_CHECK" = "OK" ]; then
    pass "GET /report?month=$MONTH → correct monthly report"
  else
    fail "GET /report?month=$MONTH → $REPORT_CHECK"
  fi

  BAD_MONTH=$(curl -s -o /dev/null -w "%{http_code}" "$BASE/report?month=not-a-month")
  if [ "$BAD_MONTH" = "400" ]; then
    pass "GET /report?month=not-a-month → 400 bad request"
  else
    fail "GET /report?month=not-a-month → expected 400, got $BAD_MONTH"
  fi
else
  fail "GET /report?month=$MONTH → HTTP $REPORT_STATUS (expected 200) — TASK 3 NOT IMPLEMENTED"
fi

# ── Summary ──────────────────────────────────────────────────────────────────
echo ""
echo "════════════════════════════════════════════════════════"
echo "Results: $PASS passed  |  $FAIL failed"
echo "════════════════════════════════════════════════════════"
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
