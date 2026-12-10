-- =========================================================
-- ПРЕДСТАВЛЕНИЯ (VIEW)
-- =========================================================

-- 1. Представление для МЕНЕДЖЕРА (Скрываем лишнее)
-- Менеджер видит клиентов, но НЕ видит их точный ежемесячный доход (это конфиденциально)
CREATE OR REPLACE VIEW view_manager_clients_gisin_a12 AS
SELECT 
    client_id, 
    passport_series || ' ' || passport_number AS passport,
    last_name, first_name, middle_name,
    birth_date,
    phone
FROM clients_gisin_a12;

-- 2. Представление для АДМИНИСТРАТОРА (Видит всё)
CREATE OR REPLACE VIEW view_admin_clients_gisin_a12 AS
SELECT * FROM clients_gisin_a12;

-- 3. Представление для АДМИНИСТРАТОРА (Аналитика по договорам)
-- Показывает ФИО клиента, сумму кредита и текущий статус
CREATE OR REPLACE VIEW view_admin_contracts_summary_gisin_a12 AS
SELECT 
    c.contract_id,
    c.application_number,
    c.contract_number,
    cl.last_name || ' ' || cl.first_name || ' ' || COALESCE(cl.middle_name, '') AS client_name,
    c.requested_amount,
    c.loan_amount,
    c.loan_term_months,
    s.status_name,
    -- Считаем остаток. COALESCE(c.loan_amount, 0) защищает нас от NULL
    (COALESCE(c.loan_amount, 0) - COALESCE((SELECT SUM(p.principal_amount) FROM payments_gisin_a12 p WHERE p.contract_id = c.contract_id), 0)) AS remaining_debt
FROM contracts_gisin_a12 c
JOIN clients_gisin_a12 cl ON c.client_id = cl.client_id
JOIN ref_contract_statuses_gisin_a12 s ON c.application_status_id = s.status_id;
