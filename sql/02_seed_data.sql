-- =========================================================
-- НАЧАЛЬНЫЕ ДАННЫЕ (СПРАВОЧНИКИ И ТЕСТОВЫЕ ЗАПИСИ)
-- =========================================================

-- 1. Заполняем справочник статусов договоров
INSERT INTO ref_contract_statuses_gisin_a12 (status_name) VALUES 
('На рассмотрении'),
('Одобрен'),
('Отклонен'),
('Закрыт');

-- 2. Заполняем справочник способов оплаты
INSERT INTO ref_payment_methods_gisin_a12 (method_name) VALUES 
('Наличные'),
('Банковская карта'),
('Перевод');

-- 3. Заполняем справочник типов платежей
INSERT INTO ref_payment_types_gisin_a12 (type_name) VALUES 
('Основной долг'),
('Проценты'),
('Штраф');

-- 4. Заполняем роли пользователей
INSERT INTO roles_gisin_a12 (role_name) VALUES 
('Администратор'),
('Менеджер');

-- 5. Создаем тестового сотрудника (Админа)
INSERT INTO employees_gisin_a12 (last_name, first_name, middle_name, phone, position) 
VALUES ('Гисин', 'Александр', 'Игоревич', '+79991234567', 'Начальник отдела');

-- 6. Создаем для него учетную запись 
INSERT INTO users_gisin_a12 (login, password_hash, role_id, employee_id) 
VALUES ('admin', 'admin123', 
        (SELECT role_id FROM roles_gisin_a12 WHERE role_name = 'Администратор'),
        (SELECT employee_id FROM employees_gisin_a12 WHERE last_name = 'Гисин'));

-- 7. Создадим тестового менеджера
INSERT INTO employees_gisin_a12 (last_name, first_name, middle_name, phone, position) 
VALUES ('Иванов', 'Петр', 'Сергеевич', '+79997654321', 'Кредитный менеджер');

INSERT INTO users_gisin_a12 (login, password_hash, role_id, employee_id) 
VALUES ('manager', 'manager123', 
        (SELECT role_id FROM roles_gisin_a12 WHERE role_name = 'Менеджер'),
        (SELECT employee_id FROM employees_gisin_a12 WHERE last_name = 'Иванов'));
