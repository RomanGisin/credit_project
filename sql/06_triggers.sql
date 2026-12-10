-- =========================================================
-- ТРИГГЕРЫ
-- =========================================================

-- 1. Создаем таблицу для логов (куда будут писаться триггеры)
CREATE TABLE audit_log_gisin_a12 (
    log_id SERIAL PRIMARY KEY,
    table_name VARCHAR(50),
    operation VARCHAR(10),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    db_user VARCHAR(50) DEFAULT current_user
);

-- 2. Создаем функцию для триггера
CREATE OR REPLACE FUNCTION fn_audit_trigger_gisin_a12()
RETURNS TRIGGER AS $$
BEGIN
    IF (TG_OP = 'DELETE') THEN
        INSERT INTO audit_log_gisin_a12(table_name, operation) VALUES (TG_TABLE_NAME, 'DELETE');
        RETURN OLD;
    ELSIF (TG_OP = 'UPDATE') THEN
        INSERT INTO audit_log_gisin_a12(table_name, operation) VALUES (TG_TABLE_NAME, 'UPDATE');
        RETURN NEW;
    ELSIF (TG_OP = 'INSERT') THEN
        INSERT INTO audit_log_gisin_a12(table_name, operation) VALUES (TG_TABLE_NAME, 'INSERT');
        RETURN NEW;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- 3. Вешаем триггеры на КАЖДУЮ таблицу (выполняем для всех наших 9 таблиц)
CREATE TRIGGER trg_audit_clients_gisin_a12
    AFTER INSERT OR UPDATE OR DELETE ON clients_gisin_a12
    FOR EACH ROW EXECUTE FUNCTION fn_audit_trigger_gisin_a12();

CREATE TRIGGER trg_audit_contracts_gisin_a12
    AFTER INSERT OR UPDATE OR DELETE ON contracts_gisin_a12
    FOR EACH ROW EXECUTE FUNCTION fn_audit_trigger_gisin_a12();

CREATE TRIGGER trg_audit_payments_gisin_a12
    AFTER INSERT OR UPDATE OR DELETE ON payments_gisin_a12
    FOR EACH ROW EXECUTE FUNCTION fn_audit_trigger_gisin_a12();

CREATE TRIGGER trg_audit_employees_gisin_a12
    AFTER INSERT OR UPDATE OR DELETE ON employees_gisin_a12
    FOR EACH ROW EXECUTE FUNCTION fn_audit_trigger_gisin_a12();

CREATE TRIGGER trg_audit_users_gisin_a12
    AFTER INSERT OR UPDATE OR DELETE ON users_gisin_a12
    FOR EACH ROW EXECUTE FUNCTION fn_audit_trigger_gisin_a12();

CREATE TRIGGER trg_audit_roles_gisin_a12
    AFTER INSERT OR UPDATE OR DELETE ON roles_gisin_a12
    FOR EACH ROW EXECUTE FUNCTION fn_audit_trigger_gisin_a12();

CREATE TRIGGER trg_audit_ref_contract_statuses_gisin_a12
    AFTER INSERT OR UPDATE OR DELETE ON ref_contract_statuses_gisin_a12
    FOR EACH ROW EXECUTE FUNCTION fn_audit_trigger_gisin_a12();

CREATE TRIGGER trg_audit_ref_payment_methods_gisin_a12
    AFTER INSERT OR UPDATE OR DELETE ON ref_payment_methods_gisin_a12
    FOR EACH ROW EXECUTE FUNCTION fn_audit_trigger_gisin_a12();

CREATE TRIGGER trg_audit_ref_payment_types_gisin_a12
    AFTER INSERT OR UPDATE OR DELETE ON ref_payment_types_gisin_a12
    FOR EACH ROW EXECUTE FUNCTION fn_audit_trigger_gisin_a12();

-- =========================================================
-- БОНУС: Бизнес-триггер на договоры
-- Если статус меняется на 'Одобрен', автоматически ставим дату договора
-- =========================================================
CREATE OR REPLACE FUNCTION fn_approve_contract_gisin_a12()
RETURNS TRIGGER AS $$
BEGIN
    -- Если статус изменился на ID=2 ('Одобрен') и дата договора еще не стоит
    IF NEW.application_status_id = 2 AND OLD.application_status_id != 2 THEN
        NEW.contract_date := CURRENT_DATE;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_approve_contract_gisin_a12
    BEFORE UPDATE ON contracts_gisin_a12
    FOR EACH ROW EXECUTE FUNCTION fn_approve_contract_gisin_a12();
