-- =========================================================
-- ФУНКЦИИ
-- =========================================================

-- 1. СКАЛЯРНАЯ ФУНКЦИЯ
-- Считает общую сумму основного долга, выплаченного клиентом по всем его договорам.
CREATE OR REPLACE FUNCTION fn_get_client_paid_principal_gisin_a12(p_client_id INT)
RETURNS NUMERIC AS $$
DECLARE
    total_paid NUMERIC;
BEGIN
    SELECT COALESCE(SUM(p.principal_amount), 0)
    INTO total_paid
    FROM payments_gisin_a12 p
    JOIN contracts_gisin_a12 c ON p.contract_id = c.contract_id
    WHERE c.client_id = p_client_id;

    RETURN total_paid;
END;
$$ LANGUAGE plpgsql;
COMMENT ON FUNCTION fn_get_client_paid_principal_gisin_a12(INT) IS 'Скалярная функция: возвращает сумму выплаченного основного долга по клиенту';

-- 2. ТАБЛИЧНАЯ ФУНКЦИЯ
-- Возвращает список всех платежей по конкретному клиенту с деталями
CREATE OR REPLACE FUNCTION fn_get_client_payment_history_gisin_a12(p_client_id INT)
RETURNS TABLE (
    payment_date DATE,
    contract_number VARCHAR,
    payment_amount NUMERIC,
    principal_amount NUMERIC,
    interest_amount NUMERIC,
    payment_type VARCHAR
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        p.payment_date,
        c.contract_number,
        p.payment_amount,
        p.principal_amount,
        p.interest_amount,
        t.type_name
    FROM payments_gisin_a12 p
    JOIN contracts_gisin_a12 c ON p.contract_id = c.contract_id
    JOIN ref_payment_types_gisin_a12 t ON p.payment_type_id = t.type_id
    WHERE c.client_id = p_client_id
    ORDER BY p.payment_date DESC;
END;
$$ LANGUAGE plpgsql;
