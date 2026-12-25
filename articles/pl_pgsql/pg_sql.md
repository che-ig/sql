# PL/pgSQL — процедурный язык PostgreSQL

## Что такое PL/pgSQL

**PL/pgSQL** — это процедурный язык программирования, встроенный в PostgreSQL. В отличие от SQL-функций (которые содержат только SQL-команды), PL/pgSQL позволяет писать **полноценные программы** с переменными, циклами, условиями, обработкой исключений и сложной логикой.

**Когда использовать PL/pgSQL вместо SQL:**

- Нужны переменные для промежуточных вычислений
- Требуется циклическая обработка данных
- Нужна условная логика (IF/ELSE, CASE)
- Требуется обработка исключений
- Нужно вернуть результат через RETURN, а не через SELECT
- Сложная бизнес-логика, которую нельзя выразить одним SQL-запросом

---

## 1. Синтаксис CREATE FUNCTION

```sql
CREATE [OR REPLACE] FUNCTION имя_функции(
    параметр1 тип1 [DEFAULT значение],
    параметр2 тип2
)
RETURNS тип_возврата
AS $$
DECLARE
    -- объявление переменных
BEGIN
    -- тело функции
    RETURN значение;
END;
$$ LANGUAGE plpgsql;
```

### Компоненты синтаксиса

| Компонент                    | Описание                                     |
| ---------------------------- | -------------------------------------------- |
| `CREATE OR REPLACE FUNCTION` | Создание или переопределение функции         |
| `имя_функции(параметры)`     | Имя и список параметров с типами             |
| `RETURNS тип_возврата`       | Тип возвращаемого значения                   |
| `DECLARE`                    | Секция объявления переменных (необязательна) |
| `BEGIN ... END`              | Тело функции                                 |
| `RETURN`                     | Возврат значения                             |
| `$$ ... $$`                  | Dollar quoting для тела функции              |
| `LANGUAGE plpgsql`           | Указание языка реализации                    |

### Пример базовой функции

```sql
CREATE OR REPLACE FUNCTION calculate_discount(
    price numeric,
    discount_percent numeric
)
RETURNS numeric AS $$
DECLARE
    discount_amount numeric;
    final_price numeric;
BEGIN
    discount_amount := price * (discount_percent / 100);
    final_price := price - discount_amount;
    RETURN final_price;
END;
$$ LANGUAGE plpgsql;

-- Использование
SELECT calculate_discount(1000, 15);  -- Вернёт 850
```

---

## 2. BEGIN / END — блоки кода, не транзакции

### Что такое BEGIN/END в PL/pgSQL

`BEGIN` и `END` в PL/pgSQL — это **блоки кода**, а **не транзакции**. Они определяют область видимости переменных и структуру программы.

**Ключевое отличие от транзакций:**

- `BEGIN ... END` в PL/pgSQL — это **синтаксическая конструкция** для группировки операторов
- `BEGIN ... COMMIT/ROLLBACK` в SQL — это **управление транзакциями**

### Вложенные блоки

PL/pgSQL поддерживает вложенные блоки с собственными DECLARE-секциями:

```sql
CREATE OR REPLACE FUNCTION nested_blocks_example()
RETURNS void AS $$
DECLARE
    outer_var text := 'внешняя переменная';
BEGIN
    RAISE NOTICE 'Внешний блок: %', outer_var;

    -- Вложенный блок
    DECLARE
        inner_var text := 'внутренняя переменная';
    BEGIN
        RAISE NOTICE 'Внутренний блок: %', inner_var;
        RAISE NOTICE 'Доступ к внешней: %', outer_var;
    END;

    -- inner_var здесь недоступна
    RAISE NOTICE 'Снова внешний блок';
END;
$$ LANGUAGE plpgsql;
```

### Обработка исключений в блоках

```sql
CREATE OR REPLACE FUNCTION safe_division(a numeric, b numeric)
RETURNS numeric AS $$
BEGIN
    RETURN a / b;
EXCEPTION
    WHEN division_by_zero THEN
        RAISE NOTICE 'Деление на ноль, возвращаем NULL';
        RETURN NULL;
    WHEN OTHERS THEN
        RAISE NOTICE 'Неизвестная ошибка: %', SQLERRM;
        RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Использование
SELECT safe_division(10, 2);  -- 5
SELECT safe_division(10, 0);  -- NULL (с уведомлением)
```

---

## 3. Создание переменных

### Секция DECLARE

Переменные объявляются в секции `DECLARE` перед `BEGIN`:

```sql
DECLARE
    переменная тип [NOT NULL] [DEFAULT значение];
    переменная тип := значение;
```

### Типы переменных

```sql
DECLARE
    -- Скалярные типы
    v_count integer := 0;
    v_name text := 'Иван';
    v_price numeric(10, 2) := 99.99;
    v_is_active boolean := true;
    v_created_at timestamp := CURRENT_TIMESTAMP;

    -- Тип на основе столбца таблицы
    v_customer_name customers.company_name%TYPE;

    -- Тип на основе всей строки таблицы
    v_customer_record customers%ROWTYPE;

    -- Массивы
    v_tags text[] := ARRAY['sql', 'postgres', 'plpgsql'];
    v_numbers integer[] := '{1, 2, 3, 4, 5}';

    -- RECORD (для динамических результатов)
    v_record record;
```

### Пример использования переменных

```sql
CREATE OR REPLACE FUNCTION get_customer_stats(cust_id int)
RETURNS text AS $$
DECLARE
    v_company_name text;
    v_order_count integer;
    v_total_spent numeric;
    v_avg_order numeric;
    v_result text;
BEGIN
    -- Получаем название компании
    SELECT company_name INTO v_company_name
    FROM customers
    WHERE customer_id = cust_id;

    -- Получаем статистику заказов
    SELECT COUNT(*), COALESCE(SUM(total_amount), 0)
    INTO v_order_count, v_total_spent
    FROM orders
    WHERE customer_id = cust_id;

    -- Вычисляем средний заказ
    IF v_order_count > 0 THEN
        v_avg_order := v_total_spent / v_order_count;
    ELSE
        v_avg_order := 0;
    END IF;

    -- Формируем результат
    v_result := format(
        'Клиент: %s, Заказов: %d, Потрачено: %.2f, Средний: %.2f',
        v_company_name, v_order_count, v_total_spent, v_avg_order
    );

    RETURN v_result;
END;
$$ LANGUAGE plpgsql;

-- Использование
SELECT get_customer_stats(1);
```

### Присваивание значений

```sql
DECLARE
    v_x integer := 10;
    v_y integer;
BEGIN
    -- Присваивание через :=
    v_y := 20;

    -- Присваивание через SELECT INTO
    SELECT COUNT(*) INTO v_y FROM customers;

    -- Присваивание через EXECUTE INTO (для динамического SQL)
    EXECUTE 'SELECT COUNT(*) FROM orders' INTO v_y;
END;
```

---

## 4. Условная логика

### IF / ELSIF / ELSE

```sql
CREATE OR REPLACE FUNCTION classify_order(total_amount numeric)
RETURNS text AS $$
BEGIN
    IF total_amount > 10000 THEN
        RETURN 'крупный заказ';
    ELSIF total_amount > 1000 THEN
        RETURN 'средний заказ';
    ELSIF total_amount > 0 THEN
        RETURN 'мелкий заказ';
    ELSE
        RETURN 'некорректная сумма';
    END IF;
END;
$$ LANGUAGE plpgsql;
```

### CASE

```sql
CREATE OR REPLACE FUNCTION get_season(month_num int)
RETURNS text AS $$
BEGIN
    CASE month_num
        WHEN 3, 4, 5 THEN
            RETURN 'весна';
        WHEN 6, 7, 8 THEN
            RETURN 'лето';
        WHEN 9, 10, 11 THEN
            RETURN 'осень';
        WHEN 12, 1, 2 THEN
            RETURN 'зима';
        ELSE
            RETURN 'неизвестный месяц';
    END CASE;
END;
$$ LANGUAGE plpgsql;
```

---

## 5. Циклы

### LOOP — бесконечный цикл с EXIT

```sql
CREATE OR REPLACE FUNCTION sum_first_n(n int)
RETURNS integer AS $$
DECLARE
    v_sum integer := 0;
    v_i integer := 1;
BEGIN
    LOOP
        v_sum := v_sum + v_i;
        v_i := v_i + 1;

        IF v_i > n THEN
            EXIT;  -- выход из цикла
        END IF;
    END LOOP;

    RETURN v_sum;
END;
$$ LANGUAGE plpgsql;

-- Использование
SELECT sum_first_n(10);  -- 55
```

### WHILE — цикл с условием

```sql
CREATE OR REPLACE FUNCTION factorial(n int)
RETURNS integer AS $$
DECLARE
    v_result integer := 1;
    v_i integer := 1;
BEGIN
    WHILE v_i <= n LOOP
        v_result := v_result * v_i;
        v_i := v_i + 1;
    END LOOP;

    RETURN v_result;
END;
$$ LANGUAGE plpgsql;

-- Использование
SELECT factorial(5);  -- 120
```

### FOR — цикл по диапазону

```sql
CREATE OR REPLACE FUNCTION generate_squares(max_val int)
RETURNS text AS $$
DECLARE
    v_result text := '';
    v_i integer;
BEGIN
    FOR v_i IN 1..max_val LOOP
        v_result := v_result || v_i || ':' || (v_i * v_i) || ', ';
    END LOOP;

    RETURN v_result;
END;
$$ LANGUAGE plpgsql;

-- Использование
SELECT generate_squares(5);  -- '1:1, 2:4, 3:9, 4:16, 5:25, '
```

### FOR — цикл по результатам запроса

```sql
CREATE OR REPLACE FUNCTION list_active_customers()
RETURNS text AS $$
DECLARE
    v_customer record;
    v_result text := '';
BEGIN
    FOR v_customer IN
        SELECT customer_id, company_name
        FROM customers
        WHERE status = 'active'
    LOOP
        v_result := v_result || v_customer.customer_id || ': ' ||
                   v_customer.company_name || E'\n';
    END LOOP;

    RETURN v_result;
END;
$$ LANGUAGE plpgsql;
```

### FOREACH — цикл по массиву

```sql
CREATE OR REPLACE FUNCTION sum_array(arr int[])
RETURNS integer AS $$
DECLARE
    v_sum integer := 0;
    v_elem integer;
BEGIN
    FOREACH v_elem IN ARRAY arr LOOP
        v_sum := v_sum + v_elem;
    END LOOP;

    RETURN v_sum;
END;
$$ LANGUAGE plpgsql;

-- Использование
SELECT sum_array(ARRAY[1, 2, 3, 4, 5]);  -- 15
```

### CONTINUE — пропуск итерации

```sql
CREATE OR REPLACE FUNCTION skip_even_numbers(max_val int)
RETURNS text AS $$
DECLARE
    v_result text := '';
    v_i integer;
BEGIN
    FOR v_i IN 1..max_val LOOP
        IF v_i % 2 = 0 THEN
            CONTINUE;  -- пропускаем чётные
        END IF;
        v_result := v_result || v_i || ' ';
    END LOOP;

    RETURN v_result;
END;
$$ LANGUAGE plpgsql;

-- Использование
SELECT skip_even_numbers(10);  -- '1 3 5 7 9 '
```

---

## 6. RETURN vs RETURN QUERY

### RETURN — возврат скалярного значения

Используется, когда функция возвращает **одно значение** (число, строку, запись):

```sql
CREATE OR REPLACE FUNCTION get_customer_name(cust_id int)
RETURNS text AS $$
DECLARE
    v_name text;
BEGIN
    SELECT company_name INTO v_name
    FROM customers
    WHERE customer_id = cust_id;

    RETURN v_name;  -- возвращаем одно значение
END;
$$ LANGUAGE plpgsql;

-- Использование
SELECT get_customer_name(1);  -- 'Around the Horn'
```

### RETURN QUERY — возврат набора строк

Используется, когда функция возвращает **таблицу** (SETOF или TABLE):

```sql
CREATE OR REPLACE FUNCTION get_orders_by_customer(cust_id int)
RETURNS TABLE(
    order_id int,
    order_date date,
    total_amount numeric
) AS $$
BEGIN
    RETURN QUERY
    SELECT o.order_id, o.order_date,
           SUM(od.unit_price * od.quantity) AS total_amount
    FROM orders o
    JOIN order_details od ON o.order_id = od.order_id
    WHERE o.customer_id = cust_id
    GROUP BY o.order_id, o.order_date;
END;
$$ LANGUAGE plpgsql;

-- Использование
SELECT * FROM get_orders_by_customer(1);
```

### Комбинация RETURN и RETURN QUERY

Можно использовать оба в одной функции:

```sql
CREATE OR REPLACE FUNCTION process_and_return(
    threshold numeric
)
RETURNS TABLE(
    product_name text,
    adjusted_price numeric
) AS $$
DECLARE
    v_count integer := 0;
BEGIN
    -- Логируем начало обработки
    RAISE NOTICE 'Начинаем обработку с порогом %', threshold;

    -- Возвращаем результат запроса
    RETURN QUERY
    SELECT p.product_name,
           CASE
               WHEN p.unit_price > threshold THEN p.unit_price * 1.1
               ELSE p.unit_price
           END
    FROM products p
    WHERE p.units_in_stock > 0;

    -- Получаем количество обработанных строк
    GET DIAGNOSTICS v_count = ROW_COUNT;

    -- Логируем завершение
    RAISE NOTICE 'Обработано строк: %', v_count;

    -- RETURN не нужен, так как RETURN QUERY уже вернул данные
END;
$$ LANGUAGE plpgsql;
```

### RETURN NEXT — построчное добавление

Альтернатива `RETURN QUERY` для построчного формирования результата:

```sql
CREATE OR REPLACE FUNCTION generate_fibonacci(n int)
RETURNS TABLE(fib_number bigint) AS $$
DECLARE
    v_a bigint := 0;
    v_b bigint := 1;
    v_temp bigint;
    v_i integer;
BEGIN
    FOR v_i IN 1..n LOOP
        RETURN NEXT;  -- добавляем текущую строку (fib_number уже установлен)
        v_temp := v_a + v_b;
        v_a := v_b;
        v_b := v_temp;
    END LOOP;
END;
$$ LANGUAGE plpgsql;

-- Использование
SELECT * FROM generate_fibonacci(10);
```

---

## 7. Практические примеры

### Пример 1: Массовое обновление с логированием

```sql
CREATE OR REPLACE FUNCTION update_prices(
    category_id int,
    increase_percent numeric
)
RETURNS integer AS $$
DECLARE
    v_count integer := 0;
    v_product record;
BEGIN
    FOR v_product IN
        SELECT product_id, product_name, unit_price
        FROM products
        WHERE category_id = update_prices.category_id
    LOOP
        UPDATE products
        SET unit_price = unit_price * (1 + increase_percent / 100)
        WHERE product_id = v_product.product_id;

        v_count := v_count + 1;

        RAISE NOTICE 'Обновлён товар: %, новая цена: %',
            v_product.product_name,
            v_product.unit_price * (1 + increase_percent / 100);
    END LOOP;

    RETURN v_count;
END;
$$ LANGUAGE plpgsql;

-- Использование
SELECT update_prices(1, 10);  -- Увеличить цены в категории 1 на 10%
```

### Пример 2: Валидация данных перед вставкой

```sql
CREATE OR REPLACE FUNCTION validate_and_insert_customer(
    p_company_name text,
    p_contact_name text,
    p_email text
)
RETURNS boolean AS $$
DECLARE
    v_email_valid boolean;
    v_email_exists boolean;
BEGIN
    -- Проверка email
    IF p_email !~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$' THEN
        RAISE EXCEPTION 'Некорректный email: %', p_email;
        RETURN false;
    END IF;

    -- Проверка уникальности email
    SELECT EXISTS(
        SELECT 1 FROM customers WHERE email = p_email
    ) INTO v_email_exists;

    IF v_email_exists THEN
        RAISE EXCEPTION 'Email уже используется: %', p_email;
        RETURN false;
    END IF;

    -- Вставка
    INSERT INTO customers (company_name, contact_name, email)
    VALUES (p_company_name, p_contact_name, p_email);

    RETURN true;
END;
$$ LANGUAGE plpgsql;

-- Использование
SELECT validate_and_insert_customer('New Corp', 'John', 'john@newcorp.com');
```

### Пример 3: Агрегация с сложной логикой

```sql
CREATE OR REPLACE FUNCTION calculate_monthly_revenue(
    year int,
    month int
)
RETURNS TABLE(
    category_name text,
    total_revenue numeric,
    order_count integer,
    avg_order_value numeric
) AS $$
BEGIN
    RETURN QUERY
    WITH monthly_orders AS (
        SELECT
            c.category_name,
            o.order_id,
            SUM(od.unit_price * od.quantity * (1 - od.discount)) AS order_total
        FROM orders o
        JOIN order_details od ON o.order_id = od.order_id
        JOIN products p ON od.product_id = p.product_id
        JOIN categories c ON p.category_id = c.category_id
        WHERE EXTRACT(YEAR FROM o.order_date) = year
        AND EXTRACT(MONTH FROM o.order_date) = month
        GROUP BY c.category_name, o.order_id
    )
    SELECT
        mo.category_name,
        SUM(mo.order_total) AS total_revenue,
        COUNT(*) AS order_count,
        AVG(mo.order_total) AS avg_order_value
    FROM monthly_orders mo
    GROUP BY mo.category_name
    ORDER BY total_revenue DESC;
END;
$$ LANGUAGE plpgsql;

-- Использование
SELECT * FROM calculate_monthly_revenue(1996, 7);
```

---

## 8. Отладка и диагностика

### RAISE — вывод сообщений

```sql
RAISE NOTICE 'Информационное сообщение: %', variable;
RAISE WARNING 'Предупреждение: %', variable;
RAISE EXCEPTION 'Критическая ошибка: %', variable;
```

### GET DIAGNOSTICS — получение информации о выполнении

```sql
DECLARE
    v_row_count integer;
BEGIN
    UPDATE customers SET status = 'active' WHERE last_order_date > CURRENT_DATE - 30;
    GET DIAGNOSTICS v_row_count = ROW_COUNT;
    RAISE NOTICE 'Обновлено строк: %', v_row_count;
END;
```

---

## Вывод

**PL/pgSQL** — это мощный процедурный язык для PostgreSQL, который позволяет писать сложные функции с переменными, циклами, условиями и обработкой исключений. Ключевые моменты:

1. **BEGIN/END** — блоки кода, а не транзакции
2. **DECLARE** — секция для объявления переменных с типами
3. **Циклы** — LOOP, WHILE, FOR, FOREACH для итерации
4. **RETURN** — возврат скалярного значения
5. **RETURN QUERY** — возврат набора строк (таблицы)
6. **RETURN NEXT** — построчное добавление в результат

PL/pgSQL необходим, когда SQL-функций недостаточно для реализации бизнес-логики, требующей переменных, циклов или условных операторов.
