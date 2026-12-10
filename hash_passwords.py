from app import create_app
from app.models import db, User
from werkzeug.security import generate_password_hash

app = create_app()

with app.app_context():
    users = User.query.all()
    for user in users:
        # Если пароль еще не захэширован (не начинается с pbkdf2: или scrypt:)
        if not user.password_hash.startswith(('pbkdf2:', 'scrypt:')):
            # Хэшируем текущий текстовый пароль
            user.password_hash = generate_password_hash(user.password_hash)
            print(f"Пароль для {user.login} успешно захэширован.")

    db.session.commit()
    print("Все пароли обновлены!")
