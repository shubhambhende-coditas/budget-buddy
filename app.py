from flask import Flask, request, jsonify, send_from_directory
import sqlite3
import os
from datetime import datetime

app = Flask(__name__)
DB_PATH = os.getenv('DB_PATH', 'expenses.db')


def get_db():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    return conn


def init_db():
    conn = get_db()
    conn.execute('''
        CREATE TABLE IF NOT EXISTS expenses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            description TEXT NOT NULL,
            amount REAL NOT NULL,
            category TEXT NOT NULL,
            date TEXT NOT NULL
        )
    ''')
    conn.commit()
    conn.close()


@app.route('/')
def index():
    return send_from_directory(
        os.path.join(os.path.dirname(os.path.abspath(__file__)), 'static'),
        'index.html'
    )


@app.route('/health')
def health():
    return jsonify({'status': 'ok'})


@app.route('/expenses', methods=['GET'])
def list_expenses():
    conn = get_db()
    rows = conn.execute(
        'SELECT * FROM expenses ORDER BY date DESC, id DESC'
    ).fetchall()
    conn.close()
    return jsonify([dict(r) for r in rows])


@app.route('/expenses', methods=['POST'])
def add_expense():
    data = request.get_json()
    if not data:
        return jsonify({'error': 'JSON body required'}), 400
    missing = [f for f in ('description', 'amount', 'category') if f not in data]
    if missing:
        return jsonify({'error': f'Missing: {", ".join(missing)}'}), 400
    try:
        amount = float(data['amount'])
        if amount <= 0:
            raise ValueError
    except (ValueError, TypeError):
        return jsonify({'error': 'amount must be a positive number'}), 400

    date = data.get('date') or datetime.now().strftime('%Y-%m-%d')
    conn = get_db()
    cur = conn.execute(
        'INSERT INTO expenses (description, amount, category, date) VALUES (?, ?, ?, ?)',
        (str(data['description']), amount, str(data['category']), date),
    )
    eid = cur.lastrowid
    conn.commit()
    conn.close()
    return jsonify({'id': eid, 'message': 'Expense added'}), 201


@app.route('/expenses/<int:eid>', methods=['GET'])
def get_expense(eid):
    conn = get_db()
    row = conn.execute('SELECT * FROM expenses WHERE id = ?', (eid,)).fetchone()
    conn.close()
    if row is None:
        return jsonify({'error': 'Not found'}), 404
    return jsonify(dict(row))


@app.route('/expenses/<int:eid>', methods=['DELETE'])
def delete_expense(eid):
    conn = get_db()
    result = conn.execute('DELETE FROM expenses WHERE id = ?', (eid,))
    conn.commit()
    conn.close()
    if result.rowcount == 0:
        return jsonify({'error': 'Not found'}), 404
    return jsonify({'message': 'Deleted'})


if __name__ == '__main__':
    init_db()
    port = int(os.getenv('PORT', '5000'))
    app.run(debug=False, host='0.0.0.0', port=port)
