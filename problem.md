# Budget Buddy — Pending Tasks

The features below are **not yet implemented**. They are designed for the Software Factory
to pick up, implement, and validate via `check.sh`.

---

## Task 1: Filter Expenses by Category

### Problem
`GET /expenses` currently returns all expenses regardless of category.
Users need to filter expenses by a specific category to review targeted spending.

### Expected Behaviour
When a `category` query parameter is provided, the endpoint must return only
expenses whose category matches — case-insensitive comparison.

**Examples:**
```
GET /expenses?category=food        → returns only food expenses
GET /expenses?category=FOOD        → same result (case-insensitive)
GET /expenses?category=nonexistent → returns []
GET /expenses                      → returns all expenses (no change)
```

### Acceptance Criteria
- `GET /expenses?category=food` returns only expenses with category `food`
- Matching is case-insensitive (`Food`, `FOOD`, and `food` all match)
- A category with no matching expenses returns an empty array `[]`
- Omitting the `category` parameter returns all expenses as before
- All existing unit tests continue to pass

---

## Task 2: Spending Summary Endpoint

### Problem
There is no way to see total spending per category at a glance.
Users need a summary to understand where their money is going.

### Expected Behaviour
Add `GET /summary` returning total spending grouped by category.

**Response format:**
```json
{
  "food": 14.50,
  "transport": 2.00
}
```

Each key is a category name; each value is the sum of amounts in that category,
rounded to 2 decimal places. If there are no expenses, return `{}`.

### Acceptance Criteria
- `GET /summary` returns HTTP 200
- Response is a JSON object with category names as keys and totals as values
- Totals are rounded to 2 decimal places
- Empty database returns `{}`

---

## Task 3: Monthly Expense Report

### Problem
Users want a detailed breakdown of spending for a specific month — total and
per-category — to track their monthly budget.

### Expected Behaviour
Add `GET /report?month=YYYY-MM` returning a monthly summary.

**Response format:**
```json
{
  "month": "2024-01",
  "total": 16.50,
  "by_category": {
    "food": 14.50,
    "transport": 2.00
  },
  "count": 3
}
```

If there are no expenses in the requested month, return:
```json
{"month": "YYYY-MM", "total": 0.0, "by_category": {}, "count": 0}
```

If the `month` parameter is missing or not in `YYYY-MM` format, return HTTP 400
with a JSON error message.

### Acceptance Criteria
- `GET /report?month=YYYY-MM` returns HTTP 200 with correct structure
- `total` is the sum of all expenses in that month
- `by_category` groups totals by category for that month
- `count` is the number of expense records in that month
- Missing or malformed `month` parameter returns HTTP 400
- Month with no expenses returns the zero structure shown above
