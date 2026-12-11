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
VALUES ('Гисин', 'Роман', 'Егорович', '+79991234567', 'Начальник отдела');

-- 6. Создаем для него учетную запись 
INSERT INTO users_gisin_a12 (login, password_hash, role_id, employee_id) 
VALUES ('admin', 'scrypt:32768:8:1$maFEIuYVmRxoQi22$a9b255d33add7f29a7d7d9d01ca920bd1625e47ec83f8c93b1fbcd6de715555d6805d62949c90854fed9162b049371f6c212d9fca4a9e335eb707ea2df123fae', 
        (SELECT role_id FROM roles_gisin_a12 WHERE role_name = 'Администратор'),
        (SELECT employee_id FROM employees_gisin_a12 WHERE last_name = 'Гисин'));

-- 7. Создаем тестового менеджера
INSERT INTO employees_gisin_a12 (last_name, first_name, middle_name, phone, position) 
VALUES ('Иванов', 'Петр', 'Сергеевич', '+79997654321', 'Кредитный менеджер');

INSERT INTO users_gisin_a12 (login, password_hash, role_id, employee_id) 
VALUES ('manager', 'scrypt:32768:8:1$z63k2A4z2qPzS6SJ$c7f4de72df6dd1b76f16c1c803da71b5707b9cb3f70c23d02ba64208881b3171debce63bd82ad0189bc685e1a971070b527f7229bb8df2d2132207135ef9cb7d', 
        (SELECT role_id FROM roles_gisin_a12 WHERE role_name = 'Менеджер'),
        (SELECT employee_id FROM employees_gisin_a12 WHERE last_name = 'Иванов'));
