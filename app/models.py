from flask_sqlalchemy import SQLAlchemy
from flask_login import UserMixin

db = SQLAlchemy()


class Role(db.Model):
    __tablename__ = 'roles_gisin_a12'

    role_id = db.Column(db.Integer, primary_key=True)
    role_name = db.Column(db.String(30), nullable=False, unique=True)

    users = db.relationship('User', backref='role', lazy=True)


# НОВАЯ МОДЕЛЬ: Сотрудники (чтобы SQLAlchemy знал о существовании этой таблицы)
class Employee(db.Model):
    __tablename__ = 'employees_gisin_a12'

    employee_id = db.Column(db.Integer, primary_key=True)
    last_name = db.Column(db.String(40), nullable=False)
    first_name = db.Column(db.String(30), nullable=False)
    middle_name = db.Column(db.String(40))
    phone = db.Column(db.String(20))
    position = db.Column(db.String(50), nullable=False)


class User(UserMixin, db.Model):
    __tablename__ = 'users_gisin_a12'

    user_id = db.Column(db.Integer, primary_key=True)
    login = db.Column(db.String(50), nullable=False, unique=True)
    password_hash = db.Column(db.String(255), nullable=False)
    role_id = db.Column(db.Integer, db.ForeignKey('roles_gisin_a12.role_id'), nullable=False)
    employee_id = db.Column(db.Integer, db.ForeignKey('employees_gisin_a12.employee_id'), nullable=False)

    # Связь с таблицей сотрудников (один к одному)
    employee = db.relationship('Employee', backref='user', uselist=False)

    def get_id(self):
        return str(self.user_id)

    def __repr__(self):
        return f'<User {self.login}>'
