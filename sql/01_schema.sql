-- =========================================================
-- СКРИПТ СОЗДАНИЯ ТАБЛИЦ (DDL)
-- База: credit_db_gisin_a12
-- =========================================================

-- 1. Справочники (Reference tables)
CREATE TABLE ref_contract_statuses_gisin_a12 (
    status_id SERIAL PRIMARY KEY,
    status_name VARCHAR(50) NOT NULL UNIQUE
);
COMMENT ON TABLE ref_contract_statuses_gisin_a12 IS 'Справочник статусов кредитных договоров';

CREATE TABLE ref_payment_methods_gisin_a12 (
    method_id SERIAL PRIMARY KEY,
    method_name VARCHAR(50) NOT NULL UNIQUE
);
COMMENT ON TABLE ref_payment_methods_gisin_a12 IS 'Справочник способов оплаты';

CREATE TABLE ref_payment_types_gisin_a12 (
    type_id SERIAL PRIMARY KEY,
    type_name VARCHAR(50) NOT NULL UNIQUE
);
COMMENT ON TABLE ref_payment_types_gisin_a12 IS 'Справочник типов платежей (основной долг, проценты)';

-- 2. Роли и Пользователи (для ORM)
CREATE TABLE roles_gisin_a12 (
    role_id SERIAL PRIMARY KEY,
    role_name VARCHAR(30) NOT NULL UNIQUE
);
COMMENT ON TABLE roles_gisin_a12 IS 'Роли пользователей в системе';

-- 3. Сотрудники банка
CREATE TABLE employees_gisin_a12 (
    employee_id SERIAL PRIMARY KEY,
    last_name VARCHAR(40) NOT NULL,
    first_name VARCHAR(30) NOT NULL,
    middle_name VARCHAR(40),
    phone VARCHAR(20),
    position VARCHAR(50) NOT NULL
);
COMMENT ON TABLE employees_gisin_a12 IS 'Сотрудники кредитной организации';

-- 4. Пользователи (авторизационные данные)
CREATE TABLE users_gisin_a12 (
    user_id SERIAL PRIMARY KEY,
    login VARCHAR(50) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role_id INT NOT NULL REFERENCES roles_gisin_a12(role_id),
    employee_id INT NOT NULL REFERENCES employees_gisin_a12(employee_id) ON DELETE CASCADE
);
COMMENT ON TABLE users_gisin_a12 IS 'Учетные записи для входа в приложение';

-- 5. Клиенты
CREATE TABLE clients_gisin_a12 (
    client_id SERIAL PRIMARY KEY,
    passport_series CHAR(4) NOT NULL,
    passport_number CHAR(6) NOT NULL,
    last_name VARCHAR(40) NOT NULL,
    first_name VARCHAR(30) NOT NULL,
    middle_name VARCHAR(40),
    birth_date DATE NOT NULL,
    phone VARCHAR(20),
    monthly_income NUMERIC(12,2) CHECK (monthly_income >= 0),
    CONSTRAINT uq_client_passport UNIQUE (passport_series, passport_number)
);
COMMENT ON TABLE clients_gisin_a12 IS 'Клиенты (заемщики)';

-- 6. Кредитные договоры (и заявки)
CREATE TABLE contracts_gisin_a12 (
    contract_id SERIAL PRIMARY KEY,
    application_number VARCHAR(20) NOT NULL UNIQUE, -- Номер заявки
    client_id INT NOT NULL REFERENCES clients_gisin_a12(client_id) ON DELETE RESTRICT,
    application_date DATE NOT NULL,
    requested_amount NUMERIC(10,2) NOT NULL CHECK (requested_amount > 0),
    loan_term_months SMALLINT NOT NULL CHECK (loan_term_months > 0),
    expected_rate NUMERIC(4,2) CHECK (expected_rate >= 0),
    application_status_id INT NOT NULL REFERENCES ref_contract_statuses_gisin_a12(status_id),
    
    -- Данные договора (заполняются после одобрения)
    contract_number VARCHAR(20) UNIQUE,
    contract_date DATE,
    loan_amount NUMERIC(10,2) CHECK (loan_amount > 0),
    interest_rate NUMERIC(4,2) CHECK (interest_rate >= 0),
    first_payment_date DATE,
    last_payment_date DATE,
    contract_status_id INT REFERENCES ref_contract_statuses_gisin_a12(status_id),
    
    -- Проверка: дата окончания не может быть раньше даты начала
    CONSTRAINT chk_contract_dates CHECK (last_payment_date >= first_payment_date OR first_payment_date IS NULL)
);
COMMENT ON TABLE contracts_gisin_a12 IS 'Заявки и кредитные договоры';

-- 7. Платежи
CREATE TABLE payments_gisin_a12 (
    payment_id SERIAL PRIMARY KEY,
    contract_id INT NOT NULL REFERENCES contracts_gisin_a12(contract_id) ON DELETE RESTRICT,
    payment_date DATE NOT NULL,
    payment_amount NUMERIC(12,2) NOT NULL CHECK (payment_amount > 0),
    principal_amount NUMERIC(10,2) NOT NULL CHECK (principal_amount >= 0),
    interest_amount NUMERIC(10,2) NOT NULL CHECK (interest_amount >= 0),
    payment_method_id INT NOT NULL REFERENCES ref_payment_methods_gisin_a12(method_id),
    payment_type_id INT NOT NULL REFERENCES ref_payment_types_gisin_a12(type_id),
    employee_id INT NOT NULL REFERENCES employees_gisin_a12(employee_id) ON DELETE RESTRICT,
    
    -- Сумма частей не должна превышать общую сумму платежа
    CONSTRAINT chk_payment_sum CHECK (principal_amount + interest_amount <= payment_amount)
);
COMMENT ON TABLE payments_gisin_a12 IS 'Платежи по кредитным договорам';

-- =========================================================
-- ИНДЕКСЫ (для ускорения поиска по внешним ключам и фильтрам)
-- =========================================================
CREATE INDEX idx_contracts_client ON contracts_gisin_a12(client_id);
CREATE INDEX idx_contracts_app_status ON contracts_gisin_a12(application_status_id);
CREATE INDEX idx_payments_contract ON payments_gisin_a12(contract_id);
CREATE INDEX idx_payments_date ON payments_gisin_a12(payment_date);
CREATE INDEX idx_clients_last_name ON clients_gisin_a12(last_name);
