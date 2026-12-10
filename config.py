import os
from dotenv import load_dotenv

load_dotenv()


class Config:
    SECRET_KEY = os.getenv('SECRET_KEY', 'default_secret')

    # Строка подключения для DB-API (psycopg2)
    DB_CONNECTION_STR = f"dbname={os.getenv('DB_NAME')} user={os.getenv('DB_USER')} password={
        os.getenv('DB_PASSWORD')} host={os.getenv('DB_HOST')} port={os.getenv('DB_PORT')}"

    # Строка подключения для ORM (SQLAlchemy)
    SQLALCHEMY_DATABASE_URI = f"postgresql+psycopg2://{os.getenv('DB_USER')}:{
        os.getenv('DB_PASSWORD')}@{os.getenv('DB_HOST')}:{os.getenv('DB_PORT')}/{os.getenv('DB_NAME')}"

    # Отключаем лишние предупреждения SQLAlchemy
    SQLALCHEMY_TRACK_MODIFICATIONS = False
