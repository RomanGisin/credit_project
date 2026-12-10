-- =========================================================
-- ПРОЦЕДУРЫ (CRUD)
-- =========================================================

-- 1. Добавление нового клиента
CREATE OR REPLACE PROCEDURE sp_add_client_gisin_a12(
    p_series CHAR(4),
    p_number CHAR(6),
    p_last_name VARCHAR,
    p_first_name VARCHAR,
    p_middle_name VARCHAR,
    p_birth_date DATE,
    p_phone VARCHAR,
    p_income NUMERIC
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO clients_gisin_a12 (
        passport_series, passport_number, last_name, first_name, 
        middle_name, birth_date, phone, monthly_income
    ) VALUES (
        p_series, p_number, p_last_name, p_first_name, 
        p_middle_name, p_birth_date, p_phone, p_income
    );
END;
$$;

-- 2. Обновление данных клиента (телефон и доход)
CREATE OR REPLACE PROCEDURE sp_update_client_contact_gisin_a12(
    p_client_id INT,
    p_phone VARCHAR,
    p_income NUMERIC
)
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE clients_gisin_a12
    SET phone = p_phone, monthly_income = p_income
    WHERE client_id = p_client_id;
END;
$$;

-- 3. Удаление клиента (только если у него нет договоров)
CREATE OR REPLACE PROCEDURE sp_delete_client_gisin_a12(
    p_client_id INT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_active_contracts INT;
BEGIN
    -- Проверяем, есть ли у клиента АКТИВНЫЕ договоры (не закрытые)
    SELECT COUNT(*) INTO v_active_contracts 
    FROM contracts_gisin_a12 
    WHERE client_id = p_client_id AND application_status_id != 4;

    IF v_active_contracts > 0 THEN
        RAISE EXCEPTION 'Нельзя удалить клиента, у него есть активные кредитные договоры!';
    END IF;

    -- Если активных нет, удаляем платежи по закрытым договорам
    DELETE FROM payments_gisin_a12 WHERE contract_id IN (SELECT contract_id FROM contracts_gisin_a12 WHERE client_id = p_client_id);
    -- Удаляем сами договоры
    DELETE FROM contracts_gisin_a12 WHERE client_id = p_client_id;
    -- Удаляем клиента
    DELETE FROM clients_gisin_a12 WHERE client_id = p_client_id;
END;
$$;

-- 4. Добавление нового договора (заявки)
CREATE OR REPLACE PROCEDURE sp_create_contract_gisin_a12(
    p_app_number VARCHAR,
    p_client_id INT,
    p_app_date DATE,
    p_amount NUMERIC,
    p_term SMALLINT,
    p_rate NUMERIC,
    p_status_id INT
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO contracts_gisin_a12 (
        application_number, client_id, application_date, 
        requested_amount, loan_term_months, expected_rate, application_status_id
    ) VALUES (
        p_app_number, p_client_id, p_app_date, 
        p_amount, p_term, p_rate, p_status_id
    );
END;
$$;

-- 5. Добавление платежа
CREATE OR REPLACE PROCEDURE sp_add_payment_gisin_a12(
    p_contract_id INT,
    p_date DATE,
    p_amount NUMERIC,
    p_method_id INT,
    p_type_id INT,
    p_employee_id INT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_principal NUMERIC := 0;
    v_interest NUMERIC := 0;
    v_total_paid_principal NUMERIC;
    v_loan_amount NUMERIC;
    v_status_id INT;
BEGIN
    -- ПРОВЕРКА: Узнаем статус договора
    SELECT application_status_id, loan_amount INTO v_status_id, v_loan_amount 
    FROM contracts_gisin_a12 WHERE contract_id = p_contract_id;

    IF v_status_id != 2 AND v_status_id != 4 THEN
        RAISE EXCEPTION 'Ошибка: Нельзя принять платеж по договору, который не одобрен (статус: %)', v_status_id;
    END IF;

    IF p_type_id = 1 THEN v_principal := p_amount;
    ELSIF p_type_id = 2 THEN v_interest := p_amount;
    END IF;

    INSERT INTO payments_gisin_a12 (
        contract_id, payment_date, payment_amount, principal_amount, 
        interest_amount, payment_method_id, payment_type_id, employee_id
    ) VALUES (
        p_contract_id, p_date, p_amount, v_principal, 
        v_interest, p_method_id, p_type_id, p_employee_id
    );

    IF p_type_id = 1 THEN
        SELECT COALESCE(SUM(principal_amount), 0) INTO v_total_paid_principal 
        FROM payments_gisin_a12 WHERE contract_id = p_contract_id;

        IF v_total_paid_principal >= v_loan_amount THEN
            UPDATE contracts_gisin_a12 SET application_status_id = 4, contract_status_id = 4 WHERE contract_id = p_contract_id;
        END IF;
    END IF;
END;
$$;

-- 6. Обновление статуса договора (для Администратора)
CREATE OR REPLACE PROCEDURE sp_update_contract_status_gisin_a12(
    p_contract_id INT,
    p_new_status_id INT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_req_amount NUMERIC;
    v_exp_rate NUMERIC;
    v_gen_contract_num VARCHAR;
BEGIN
    IF p_new_status_id = 2 THEN -- Если одобряем
        -- Получаем запрошенную сумму и ставку
        SELECT requested_amount, expected_rate INTO v_req_amount, v_exp_rate 
        FROM contracts_gisin_a12 WHERE contract_id = p_contract_id;
        
        -- Генерируем номер договора вида CR-123
        v_gen_contract_num := 'CR-' || floor(random() * 900 + 100)::text;

        UPDATE contracts_gisin_a12
        SET application_status_id = p_new_status_id,
            contract_status_id = p_new_status_id,
            loan_amount = v_req_amount,
            interest_rate = v_exp_rate,
            contract_number = v_gen_contract_num,
            contract_date = CURRENT_DATE
        WHERE contract_id = p_contract_id;
    ELSE
        -- Для других статусов просто меняем ID
        UPDATE contracts_gisin_a12
        SET application_status_id = p_new_status_id,
            contract_status_id = p_new_status_id
        WHERE contract_id = p_contract_id;
    END IF;
END;
$$;
