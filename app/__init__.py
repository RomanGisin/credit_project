from flask import Flask
from flask_login import LoginManager
from config import Config
from app.models import db, User

login_manager = LoginManager()
login_manager.login_view = 'main.login' # Куда перенаправлять, если не авторизован


def create_app():
    app = Flask(__name__)
    app.config.from_object(Config)

    db.init_app(app)
    login_manager.init_app(app)

    # Загружаем пользователя по ID для Flask-Login
    @login_manager.user_loader
    def load_user(user_id):
        return User.query.get(int(user_id))

    # Регистрируем маршруты
    from app.routes import main
    app.register_blueprint(main)

    return app
