-- =========================================================
-- ФУНКЦИЯ НА PYTHON (PLPYTHON3U)
-- =========================================================

-- Создаем функцию, которая принимает строку (ФИО),
-- и возвращает её в формате "Фамилия И.О."
CREATE OR REPLACE FUNCTION fn_format_fio_python_gisin_a12(full_fio TEXT)
RETURNS TEXT AS $$
    # Код на Python
    if not full_fio:
        return "Не указано"
        
    parts = full_fio.strip().split()
    
    if len(parts) == 1:
        return parts[0]
    elif len(parts) == 2:
        return f"{parts[0]} {parts[1][0]}."
    elif len(parts) >= 3:
        return f"{parts[0]} {parts[1][0]}.{parts[2][0]}."
    
    return full_fio
$$ LANGUAGE plpython3u;

COMMENT ON FUNCTION fn_format_fio_python_gisin_a12(TEXT) IS 'Функция на Python для сокращения ФИО';
