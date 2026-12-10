from flask import Blueprint, render_template, request, redirect, url_for, flash
from flask_login import login_user, logout_user, login_required, current_user
from werkzeug.security import check_password_hash
from app.models import db, User
from app.db import fetch_all, execute_procedure  # Подключаем наш DB-API
from app.db import fetch_all, execute_procedure, execute_raw_query
import re
import random 


main = Blueprint('main', __name__)


@main.route('/')
def index():
    if current_user.is_authenticated:
        return redirect(url_for('main.dashboard'))
    return redirect(url_for('main.login'))


@main.route('/login', methods=['GET', 'POST'])
def login():
    if current_user.is_authenticated:
        return redirect(url_for('main.dashboard'))

    if request.method == 'POST':
        login_input = request.form.get('login')
        password_input = request.form.get('password')
        user = User.query.filter_by(login=login_input).first()

        if user and check_password_hash(user.password_hash, password_input):
            login_user(user)
            return redirect(url_for('main.dashboard'))
        else:
            flash('Неверный логин или пароль', 'danger')

    return render_template('login.html')


@main.route('/dashboard')
@login_required
def dashboard():
    if current_user.role.role_name == 'Администратор':
        clients = fetch_all("SELECT * FROM view_admin_clients_gisin_a12 ORDER BY last_name")
        contracts = fetch_all("SELECT * FROM view_admin_contracts_summary_gisin_a12")

        # Считаем общую статистику для карточек
        stats = fetch_all("""
            SELECT 
                (SELECT COUNT(*) FROM clients_gisin_a12) as total_clients,
                (SELECT COALESCE(SUM(loan_amount), 0) FROM contracts_gisin_a12 WHERE application_status_id IN (2, 4)) as total_issued,
                (SELECT COUNT(*) FROM payments_gisin_a12) as total_payments
        """)[0]

        return render_template('dashboard_admin.html', clients=clients, contracts=contracts, stats=stats)
    else:
        return redirect(url_for('main.manager_clients'))




@main.route('/logout')
@login_required
def logout():
    logout_user()
    return redirect(url_for('main.login'))


# ==========================================
# ФУНКЦИОНАЛ МЕНЕДЖЕРА (Используем DB-API и VIEW)
# ==========================================
@main.route('/manager/clients')
@login_required
def manager_clients():
    if current_user.role.role_name != 'Менеджер':
        flash('Доступ запрещен', 'danger')
        return redirect(url_for('main.dashboard'))

    # Используем наше представление (VIEW), в котором скрыт доход клиента
    clients = fetch_all("SELECT * FROM view_manager_clients_gisin_a12 ORDER BY last_name")
    return render_template('manager_clients.html', clients=clients)


@main.route('/manager/add_client', methods=['GET', 'POST'])
@login_required
def add_client():
    if current_user.role.role_name != 'Менеджер':
        return redirect(url_for('main.dashboard'))

    if request.method == 'POST':
        # Вызываем нашу процедуру из БД (Пункт 7 задания)
        try:
            # Очищаем телефон от скобок, пробелов и дефисов, оставляя только цифры и плюс
            raw_phone = request.form['phone']
            clean_phone = re.sub(r'[^\d+]', '', raw_phone)

            execute_procedure('sp_add_client_gisin_a12', (
                request.form['passport_series'],
                request.form['passport_number'],
                request.form['last_name'],
                request.form['first_name'],
                request.form['middle_name'],
                request.form['birth_date'],
                request.form['phone'],
                float(request.form['monthly_income'])
            ))
            flash('Клиент успешно добавлен!', 'success')
            return redirect(url_for('main.manager_clients'))
        except Exception as e:
            flash(f'Ошибка при добавлении: {e}', 'danger')

    return render_template('add_client.html')


@main.route('/manager/add_contract', methods=['GET', 'POST'])
@login_required
def add_contract():
    if current_user.role.role_name != 'Менеджер':
        return redirect(url_for('main.dashboard'))

    if request.method == 'POST':
        try:
            execute_raw_query(
                "CALL sp_create_contract_gisin_a12(%s, %s, %s::date, %s, %s::smallint, %s, %s)",
                (
                    request.form['app_number'],
                    int(request.form['client_id']),
                    request.form['app_date'],
                    float(request.form['amount']),
                    int(request.form['term']),
                    float(request.form['rate']),
                    1 # 1 = 'На рассмотрении'
                )
            )
            flash('Заявка на кредит успешно создана!', 'success')
            return redirect(url_for('main.manager_clients'))
        except Exception as e:
            flash(f'Ошибка: {e}', 'danger')

    clients_list = fetch_all("SELECT client_id, last_name, first_name FROM clients_gisin_a12 ORDER BY last_name")

    # Генерируем уникальный номер заявки при открытии формы
    generated_number = f"APP-{random.randint(100, 999)}"
    return render_template('add_contract.html', clients=clients_list, generated_number=generated_number)


@main.route('/manager/client/<int:client_id>/history')
@login_required
def client_history(client_id):
    if current_user.role.role_name != 'Менеджер':
        return redirect(url_for('main.dashboard'))

    history = fetch_all("SELECT * FROM fn_get_client_payment_history_gisin_a12(%s)", (client_id,))
    client = fetch_all("SELECT last_name, first_name FROM clients_gisin_a12 WHERE client_id = %s", (client_id,))[0]

    # ВЫЗЫВАЕМ СКАЛЯРНУЮ ФУНКЦИЮ
    paid_principal = fetch_all("SELECT fn_get_client_paid_principal_gisin_a12(%s) as total", (client_id,))[0]['total']

    return render_template('client_history.html', history=history, client=client, paid_principal=paid_principal)


@main.route('/manager/edit_client/<int:client_id>', methods=['GET', 'POST'])
@login_required
def edit_client(client_id):
    if current_user.role.role_name != 'Менеджер':
        return redirect(url_for('main.dashboard'))

    if request.method == 'POST':
        try:
            import re
            raw_phone = request.form['phone']
            clean_phone = re.sub(r'[^\d+]', '', raw_phone)

            execute_procedure('sp_update_client_contact_gisin_a12', (
                client_id,
                clean_phone,
                float(request.form['monthly_income'])
            ))
            flash('Данные клиента обновлены!', 'success')
            return redirect(url_for('main.manager_clients'))
        except Exception as e:
            flash(f'Ошибка: {e}', 'danger')

    # Получаем данные клиента для заполнения формы
    client = fetch_all("SELECT * FROM clients_gisin_a12 WHERE client_id = %s", (client_id,))[0]
    return render_template('edit_client.html', client=client)


# ==========================================
# ФУНКЦИОНАЛ АДМИНИСТРАТОРА (Обновление данных)
# ==========================================
@main.route('/admin/contracts')
@login_required
def admin_contracts():
    if current_user.role.role_name != 'Администратор':
        return redirect(url_for('main.dashboard'))

    # Получаем все договоры через VIEW
    contracts = fetch_all("SELECT * FROM view_admin_contracts_summary_gisin_a12")
    return render_template('admin_contracts.html', contracts=contracts)


@main.route('/admin/approve_contract/<int:contract_id>', methods=['POST'])
@login_required
def approve_contract(contract_id):
    if current_user.role.role_name != 'Администратор':
        return redirect(url_for('main.dashboard'))

    try:
        # Меняем статус на "Одобрен" (ID = 2)
        execute_raw_query("CALL sp_update_contract_status_gisin_a12(%s, %s)", (contract_id, 2))
        flash('Договор одобрен! Дата договора установлена триггером.', 'success')
    except Exception as e:
        flash(f'Ошибка: {e}', 'danger')

    return redirect(url_for('main.admin_contracts'))


@main.route('/admin/reject_contract/<int:contract_id>', methods=['POST'])
@login_required
def reject_contract(contract_id):
    if current_user.role.role_name != 'Администратор':
        return redirect(url_for('main.dashboard'))

    try:
        # Меняем статус на "Отклонен" (ID = 3)
        execute_raw_query("CALL sp_update_contract_status_gisin_a12(%s, %s)", (contract_id, 3))
        flash('Договор отклонен.', 'warning')
    except Exception as e:
        flash(f'Ошибка: {e}', 'danger')

    return redirect(url_for('main.admin_contracts'))


@main.route('/manager/add_payment', methods=['GET', 'POST'])
@login_required
def add_payment():
    if current_user.role.role_name != 'Менеджер':
        return redirect(url_for('main.dashboard'))

    if request.method == 'POST':
        try:
            execute_raw_query(
                "CALL sp_add_payment_gisin_a12(%s, %s::date, %s, %s, %s, %s)",
                (
                    int(request.form['contract_id']),
                    request.form['payment_date'],
                    float(request.form['amount']),
                    int(request.form['method_id']),
                    int(request.form['type_id']),
                    current_user.employee_id
                )
            )
            flash('Платеж успешно зарегистрирован!', 'success')
            return redirect(url_for('main.manager_clients'))
        except Exception as e:
            flash(f'Ошибка: {e}', 'danger')

    contracts = fetch_all("""
        SELECT c.contract_id, c.application_number, cl.last_name, c.loan_amount 
        FROM contracts_gisin_a12 c
        JOIN clients_gisin_a12 cl ON c.client_id = cl.client_id
        WHERE c.application_status_id = 2
    """)
    methods = fetch_all("SELECT method_id, method_name FROM ref_payment_methods_gisin_a12")
    types = fetch_all("SELECT type_id, type_name FROM ref_payment_types_gisin_a12")

    return render_template('add_payment.html', contracts=contracts, methods=methods, types=types)


@main.route('/admin/delete_client/<int:client_id>', methods=['POST'])
@login_required
def delete_client(client_id):
    if current_user.role.role_name != 'Администратор':
        return redirect(url_for('main.dashboard'))

    try:
        execute_raw_query("CALL sp_delete_client_gisin_a12(%s)", (client_id,))
        flash('Клиент успешно удален.', 'success')
    except Exception as e:
        # Если процедура вызвала RAISE EXCEPTION, мы ловим это здесь
        flash(f'Ошибка базы данных: {e}', 'danger')

    return redirect(url_for('main.dashboard'))
