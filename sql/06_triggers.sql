-- 1. ТРИГГЕР ДЛЯ КЛИЕНТОВ (Очистка пробелов)
CREATE OR REPLACE FUNCTION fn_trim_client_names_gisin_a12()
RETURNS TRIGGER AS $$
BEGIN
    NEW.last_name = TRIM(NEW.last_name);
    NEW.first_name = TRIM(NEW.first_name);
    NEW.phone = TRIM(NEW.phone);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_clients_clean_gisin_a12
    BEFORE INSERT OR UPDATE ON clients_gisin_a12
    FOR EACH ROW EXECUTE FUNCTION fn_trim_client_names_gisin_a12();


-- 2. ТРИГГЕР ДЛЯ ДОГОВОРОВ (Бизнес-логика: дата заключения и проверка суммы)
CREATE OR REPLACE FUNCTION fn_contracts_business_gisin_a12()
RETURNS TRIGGER AS $$
BEGIN
    -- Если статус "Одобрен", ставим дату договора
    IF NEW.application_status_id = 2 AND OLD.application_status_id != 2 THEN
        NEW.contract_date := CURRENT_DATE;
    END IF;
    
    -- Запрещаем одобрять кредит на отрицательную сумму
    IF NEW.application_status_id = 2 AND NEW.requested_amount <= 0 THEN
        RAISE EXCEPTION 'Ошибка: Нельзя одобрить кредит на сумму <= 0';
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_contracts_business_gisin_a12
    BEFORE UPDATE ON contracts_gisin_a12
    FOR EACH ROW EXECUTE FUNCTION fn_contracts_business_gisin_a12();


-- 3. ТРИГГЕР ДЛЯ ПЛАТЕЖЕЙ (Защита от отрицательных сумм)
CREATE OR REPLACE FUNCTION fn_check_payment_amount_gisin_a12()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.payment_amount <= 0 THEN
        RAISE EXCEPTION 'Ошибка: Сумма платежа должна быть больше нуля';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_payments_validate_gisin_a12
    BEFORE INSERT OR UPDATE ON payments_gisin_a12
    FOR EACH ROW EXECUTE FUNCTION fn_check_payment_amount_gisin_a12();


-- 4. ТРИГГЕР ДЛЯ СОТРУДНИКОВ (Запрет на пустую должность и очистка ФИО)
CREATE OR REPLACE FUNCTION fn_employee_clean_gisin_a12()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.position IS NULL OR TRIM(NEW.position) = '' THEN
        RAISE EXCEPTION 'Ошибка: Должность сотрудника не может быть пустой';
    END IF;
    NEW.last_name = TRIM(NEW.last_name);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_employees_clean_gisin_a12
    BEFORE INSERT OR UPDATE ON employees_gisin_a12
    FOR EACH ROW EXECUTE FUNCTION fn_employee_clean_gisin_a12();


-- 5. ТРИГГЕР ДЛЯ ПОЛЬЗОВАТЕЛЕЙ (Приведение логина к нижнему регистру)
CREATE OR REPLACE FUNCTION fn_user_lowercase_gisin_a12()
RETURNS TRIGGER AS $$
BEGIN
    NEW.login = LOWER(NEW.login);
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_users_lowercase_gisin_a12
    BEFORE INSERT OR UPDATE ON users_gisin_a12
    FOR EACH ROW EXECUTE FUNCTION fn_user_lowercase_gisin_a12();


-- 6. ТРИГГЕР ДЛЯ РОЛЕЙ (Защита от удаления, если есть пользователи)
CREATE OR REPLACE FUNCTION fn_protect_role_gisin_a12()
RETURNS TRIGGER AS $$
BEGIN
    IF EXISTS (SELECT 1 FROM users_gisin_a12 WHERE role_id = OLD.role_id) THEN
        RAISE EXCEPTION 'Ошибка: Нельзя удалить роль, так как она назначена пользователям';
    END IF;
    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_roles_protect_gisin_a12
    BEFORE DELETE ON roles_gisin_a12
    FOR EACH ROW EXECUTE FUNCTION fn_protect_role_gisin_a12();


-- 7. ТРИГГЕР ДЛЯ СТАТУСОВ (Запрет удаления статуса "Одобрен")
CREATE OR REPLACE FUNCTION fn_protect_status_gisin_a12()
RETURNS TRIGGER AS $$
BEGIN
    IF OLD.status_name = 'Одобрен' THEN
        RAISE EXCEPTION 'Критический статус "Одобрен" нельзя удалять из справочника';
    END IF;
    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_status_protect_gisin_a12
    BEFORE DELETE ON ref_contract_statuses_gisin_a12
    FOR EACH ROW EXECUTE FUNCTION fn_protect_status_gisin_a12();


-- 8. ТРИГГЕР ДЛЯ МЕТОДОВ ОПЛАТЫ (Запрет удаления "Наличные")
CREATE OR REPLACE FUNCTION fn_protect_method_gisin_a12()
RETURNS TRIGGER AS $$
BEGIN
    IF OLD.method_name = 'Наличные' THEN
        RAISE EXCEPTION 'Базовый способ оплаты "Наличные" нельзя удалять';
    END IF;
    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_method_protect_gisin_a12
    BEFORE DELETE ON ref_payment_methods_gisin_a12
    FOR EACH ROW EXECUTE FUNCTION fn_protect_method_gisin_a12();


-- 9. ТРИГГЕР ДЛЯ ТИПОВ ПЛАТЕЖЕЙ (Запрет удаления "Основной долг")
CREATE OR REPLACE FUNCTION fn_protect_type_gisin_a12()
RETURNS TRIGGER AS $$
BEGIN
    IF OLD.type_name = 'Основной долг' THEN
        RAISE EXCEPTION 'Тип платежа "Основной долг" нельзя удалять, это нарушит логику системы';
    END IF;
    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_type_protect_gisin_a12
    BEFORE DELETE ON ref_payment_types_gisin_a12
    FOR EACH ROW EXECUTE FUNCTION fn_protect_type_gisin_a12();
