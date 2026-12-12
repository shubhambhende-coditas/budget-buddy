import pytest
import app as app_module
from app import app, init_db


@pytest.fixture
def client(tmp_path):
    app_module.DB_PATH = str(tmp_path / 'test.db')
    app.config['TESTING'] = True
    init_db()
    with app.test_client() as c:
        yield c
    app_module.DB_PATH = 'expenses.db'


def add(client, description, amount, category, date=None):
    body = {'description': description, 'amount': amount, 'category': category}
    if date:
        body['date'] = date
    return client.post('/expenses', json=body)


# --- health -----------------------------------------------------------------

def test_health(client):
    r = client.get('/health')
    assert r.status_code == 200
    assert r.get_json()['status'] == 'ok'


# --- add expense -------------------------------------------------------------

def test_add_success(client):
    r = add(client, 'Coffee', 4.5, 'food')
    assert r.status_code == 201
    assert 'id' in r.get_json()


def test_add_missing_field(client):
    r = client.post('/expenses', json={'description': 'x', 'amount': 1.0})
    assert r.status_code == 400


def test_add_negative_amount(client):
    r = add(client, 'x', -5, 'food')
    assert r.status_code == 400


def test_add_no_body(client):
    r = client.post('/expenses', content_type='application/json')
    assert r.status_code == 400


def test_add_custom_date(client):
    r = add(client, 'Book', 15.0, 'education', date='2024-03-15')
    assert r.status_code == 201
    eid = r.get_json()['id']
    detail = client.get(f'/expenses/{eid}').get_json()
    assert detail['date'] == '2024-03-15'


# --- list expenses -----------------------------------------------------------

def test_list_empty(client):
    r = client.get('/expenses')
    assert r.status_code == 200
    assert r.get_json() == []


def test_list_all(client):
    add(client, 'Coffee', 4.5, 'food')
    add(client, 'Bus', 2.0, 'transport')
    r = client.get('/expenses')
    assert r.status_code == 200
    assert len(r.get_json()) == 2


# --- get single expense ------------------------------------------------------

def test_get_expense(client):
    eid = add(client, 'Book', 15.0, 'education').get_json()['id']
    r = client.get(f'/expenses/{eid}')
    assert r.status_code == 200
    assert r.get_json()['description'] == 'Book'


def test_get_nonexistent(client):
    r = client.get('/expenses/9999')
    assert r.status_code == 404


# --- delete expense ----------------------------------------------------------

def test_delete(client):
    eid = add(client, 'Magazine', 5.0, 'misc').get_json()['id']
    r = client.delete(f'/expenses/{eid}')
    assert r.status_code == 200
    assert client.get(f'/expenses/{eid}').status_code == 404


def test_delete_nonexistent(client):
    r = client.delete('/expenses/9999')
    assert r.status_code == 404
