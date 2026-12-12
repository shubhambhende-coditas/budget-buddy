# Budget Buddy — Expense Tracker API

A lightweight REST API for recording and querying personal expenses.
Built with Python + Flask, persisted in SQLite — no external services needed.

## Setup

**Requirements:** Python 3.9+

```bash
pip install -r requirements.txt
```

## Running the Application

```bash
python app.py
```

API is available at `http://localhost:5000`.

To use a different port:
```bash
PORT=8080 python app.py
```

## API Reference

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/health` | Health check |
| GET | `/expenses` | List all expenses |
| POST | `/expenses` | Add a new expense |
| GET | `/expenses/:id` | Get a single expense |
| DELETE | `/expenses/:id` | Delete an expense |

### Add an expense

```bash
curl -X POST http://localhost:5000/expenses \
  -H "Content-Type: application/json" \
  -d '{"description": "Coffee", "amount": 4.5, "category": "food"}'
```

**Required fields:** `description`, `amount` (positive number), `category`  
**Optional:** `date` — defaults to today, format `YYYY-MM-DD`

### Example responses

```
GET /expenses
[
  {"id": 1, "description": "Coffee", "amount": 4.5, "category": "food", "date": "2024-01-15"}
]

DELETE /expenses/1
{"message": "Deleted"}
```

## Running Tests

```bash
python -m pytest tests/ -v
```

## Validation Script

```bash
bash check.sh
```

Checks file structure, runs unit tests, starts the server, and validates both
core functionality and the pending task implementations (Tasks 1–3 from `problem.md`).

**Before factory runs:** core checks pass, task checks fail.  
**After factory implements tasks:** all checks pass.

## Pending Tasks

See [`problem.md`](./problem.md) for three features not yet implemented:

1. **Category filter** — `GET /expenses?category=food`
2. **Spending summary** — `GET /summary`
3. **Monthly report** — `GET /report?month=YYYY-MM`
