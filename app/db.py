import psycopg2
from psycopg2.extras import DictCursor
from config import Config


def get_db_connection():
    """Создает соединение с БД через DB-API"""
    return psycopg2.connect(Config.DB_CONNECTION_STR)


def fetch_all(query, params=None):
    """Выполняет SELECT и возвращает список словарей"""
    with get_db_connection() as conn:
        with conn.cursor(cursor_factory=DictCursor) as cur:
            cur.execute(query, params)
            return cur.fetchall()


def execute_procedure(proc_name, params):
    """Вызывает хранимую процедуру (CALL)"""
    with get_db_connection() as conn:
        with conn.cursor() as cur:
            # Формируем строку вызова процедуры с нужным количеством параметров
            placeholders = ', '.join(['%s'] * len(params))
            query = f"CALL {proc_name}({placeholders})"
            cur.execute(query, params)
            conn.commit()


def execute_raw_query(query, params=None):
    """Выполняет любой SQL-запрос (INSERT, UPDATE, DELETE, CALL)"""
    with get_db_connection() as conn:
        with conn.cursor() as cur:
            cur.execute(query, params)
            conn.commit()
