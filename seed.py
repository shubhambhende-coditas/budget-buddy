"""
seed.py — populates the database with realistic demo data.
Run once: uv run python seed.py
"""
import sqlite3
import os

DB_PATH = os.getenv('DB_PATH', 'expenses.db')

EXPENSES = [
    # December 2026 (current month)
    ("2026-12-01", "Monthly bus pass",         45.00, "transport"),
    ("2026-12-01", "Grocery run - Whole Foods", 87.40, "food"),
    ("2026-12-02", "Electricity bill",          63.20, "utilities"),
    ("2026-12-03", "Lunch at Chipotle",         14.50, "food"),
    ("2026-12-04", "Uber to airport",           32.00, "transport"),
    ("2026-12-05", "Morning coffee",             4.75, "food"),
    ("2026-12-06", "Netflix subscription",      15.99, "entertainment"),
    ("2026-12-07", "Python Bootcamp - Udemy",   29.99, "education"),
    ("2026-12-08", "Pharmacy - vitamins",       22.50, "health"),
    ("2026-12-09", "Dinner - The Italian Place",48.00, "food"),
    ("2026-12-09", "Metro card top-up",         20.00, "transport"),
    ("2026-12-10", "New running shoes",         89.99, "shopping"),
    ("2026-12-11", "Spotify premium",           10.99, "entertainment"),
    ("2026-12-11", "Lunch - office canteen",    11.20, "food"),
    ("2026-12-12", "Internet bill",             49.00, "utilities"),

    # November 2026
    ("2026-11-01", "Monthly bus pass",          45.00, "transport"),
    ("2026-11-02", "Supermarket weekly shop",   73.60, "food"),
    ("2026-11-05", "Electricity bill",          58.90, "utilities"),
    ("2026-11-07", "Cinema - Interstellar 2",   24.00, "entertainment"),
    ("2026-11-10", "Doctor consultation",       80.00, "health"),
    ("2026-11-12", "AWS Certification course", 149.00, "education"),
    ("2026-11-14", "Groceries",                 61.30, "food"),
    ("2026-11-18", "Grab ride",                 18.00, "transport"),
    ("2026-11-20", "Winter jacket",            119.00, "shopping"),
    ("2026-11-25", "Thanksgiving dinner",       95.00, "food"),
    ("2026-11-28", "YouTube Premium",           13.99, "entertainment"),

    # October 2026
    ("2026-10-03", "Grocery run",               68.40, "food"),
    ("2026-10-05", "Monthly bus pass",          45.00, "transport"),
    ("2026-10-08", "Electricity bill",          55.00, "utilities"),
    ("2026-10-10", "React course - Frontend Masters", 39.00, "education"),
    ("2026-10-15", "Gym membership",            35.00, "health"),
    ("2026-10-18", "Concert tickets",           75.00, "entertainment"),
    ("2026-10-22", "Groceries",                 54.20, "food"),
    ("2026-10-25", "New headphones",            59.99, "shopping"),
]

def seed():
    conn = sqlite3.connect(DB_PATH)
    conn.execute('''
        CREATE TABLE IF NOT EXISTS expenses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            description TEXT NOT NULL,
            amount REAL NOT NULL,
            category TEXT NOT NULL,
            date TEXT NOT NULL
        )
    ''')

    existing = conn.execute('SELECT COUNT(*) FROM expenses').fetchone()[0]
    if existing > 0:
        print(f"Database already has {existing} records. Clearing and re-seeding…")
        conn.execute('DELETE FROM expenses')

    conn.executemany(
        'INSERT INTO expenses (date, description, amount, category) VALUES (?,?,?,?)',
        EXPENSES
    )
    conn.commit()
    count = conn.execute('SELECT COUNT(*) FROM expenses').fetchone()[0]
    conn.close()
    print(f"[OK] Seeded {count} expenses into {DB_PATH}")
    print(f"  Categories: food, transport, utilities, entertainment, education, health, shopping")
    print(f"  Date range: October-December 2026")

if __name__ == '__main__':
    seed()
