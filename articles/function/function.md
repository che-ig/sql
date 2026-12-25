# Возврат наборов данных из функций PostgreSQL

## 1. RETURNS SETOF data_type

Возвращает набор скалярных значений одного типа.

### Пример 1: Генерация последовательности чисел

```sql
CREATE OR REPLACE FUNCTION generate_range(start_val int, end_val int)
RETURNS SETOF int AS $$
    SELECT generate_series(start_val, end_val);
$$ LANGUAGE SQL;

-- Использование
SELECT * FROM generate_range(1, 5);
-- Результат: 1, 2, 3, 4, 5

-- В подзапросе
SELECT val * 2 AS doubled FROM generate_range(1, 3) AS val;
-- Результат: 2, 4, 6
```

### Пример 2: Получение списка уникальных значений

```sql
CREATE OR REPLACE FUNCTION get_unique_cities()
RETURNS SETOF text AS $$
    SELECT DISTINCT city FROM customers ORDER BY city;
$$ LANGUAGE SQL;

-- Использование
SELECT * FROM get_unique_cities();
-- Результат: 'London', 'Madrid', 'New York', ...

-- Фильтрация результатов функции
SELECT city FROM get_unique_cities() WHERE city LIKE 'L%';
```

### Пример 3: Разбиение строки на слова

```sql
CREATE OR REPLACE FUNCTION split_words(text_input text)
RETURNS SETOF text AS $$
    SELECT unnest(string_to_array(text_input, ' '));
$$ LANGUAGE SQL;

-- Использование
SELECT * FROM split_words('hello world foo bar');
-- Результат: 'hello', 'world', 'foo', 'bar'

-- Подсчёт слов
SELECT COUNT(*) FROM split_words('one two three four five');
-- Результат: 5
```

---

## 2. RETURNS SETOF table

Возвращает все столбцы существующей таблицы или пользовательского типа.

### Пример 1: Фильтрация таблицы с дополнительной логикой

```sql
CREATE OR REPLACE FUNCTION get_active_customers()
RETURNS SETOF customers AS $$
    SELECT * FROM customers
    WHERE status = 'active'
    AND last_order_date >= CURRENT_DATE - INTERVAL '6 months';
$$ LANGUAGE SQL;

-- Использование
SELECT * FROM get_active_customers();
-- Возвращает все столбцы таблицы customers

-- Можно обращаться к столбцам
SELECT customer_id, company_name FROM get_active_customers();

-- JOIN с другими таблицами
SELECT c.*, o.order_id
FROM get_active_customers() c
LEFT JOIN orders o ON c.customer_id = o.customer_id;
```

### Пример 2: Рекурсивный обход иерархии

```sql
-- Таблица сотрудников с иерархией
CREATE TABLE employees (
    emp_id int PRIMARY KEY,
    name text,
    manager_id int REFERENCES employees(emp_id)
);

CREATE OR REPLACE FUNCTION get_subordinates(manager int)
RETURNS SETOF employees AS $$
    WITH RECURSIVE sub AS (
        SELECT * FROM employees WHERE emp_id = manager
        UNION ALL
        SELECT e.* FROM employees e
        INNER JOIN sub s ON e.manager_id = s.emp_id
    )
    SELECT * FROM sub WHERE emp_id != manager;
$$ LANGUAGE SQL;

-- Использование
SELECT * FROM get_subordinates(1);
-- Возвращает всех подчинённых менеджера с ID=1
```

### Пример 3: Пользовательский тип

```sql
-- Создание типа
CREATE TYPE product_summary AS (
    product_name text,
    total_sold int,
    total_revenue numeric
);

CREATE OR REPLACE FUNCTION get_top_products(limit_count int)
RETURNS SETOF product_summary AS $$
    SELECT
        p.product_name,
        SUM(od.quantity) AS total_sold,
        SUM(od.quantity * od.unit_price) AS total_revenue
    FROM products p
    JOIN order_details od ON p.product_id = od.product_id
    GROUP BY p.product_name
    ORDER BY total_revenue DESC
    LIMIT limit_count;
$$ LANGUAGE SQL;

-- Использование
SELECT * FROM get_top_products(10);
-- Возвращает столбцы: product_name, total_sold, total_revenue
```

---

## 3. RETURNS SETOF record

Используется, когда структура результата неизвестна на этапе создания функции.

### Пример 1: Динамический запрос к разным таблицам

```sql
CREATE OR REPLACE FUNCTION query_table(table_name text)
RETURNS SETOF record AS $$
    EXECUTE format('SELECT * FROM %I', table_name);
$$ LANGUAGE plpgsql;

-- Использование (нужно указать структуру результата)
SELECT * FROM query_table('customers') AS (customer_id int, company_name text, city text);

SELECT * FROM query_table('products') AS (product_id int, product_name text, unit_price numeric);
```

### Пример 2: Функция с условной структурой результата

```sql
CREATE OR REPLACE FUNCTION get_data(mode text)
RETURNS SETOF record AS $$
BEGIN
    IF mode = 'summary' THEN
        RETURN QUERY
        SELECT category_name, COUNT(*)::int AS cnt
        FROM products
        GROUP BY category_name;
    ELSIF mode = 'details' THEN
        RETURN QUERY
        SELECT product_name::text, unit_price::numeric
        FROM products;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Использование
SELECT * FROM get_data('summary') AS (name text, count int);
SELECT * FROM get_data('details') AS (name text, price numeric);
```

### Пример 3: Обобщённая функция агрегации

```sql
CREATE OR REPLACE FUNCTION aggregate_column(
    table_name text,
    column_name text,
    agg_type text
)
RETURNS SETOF record AS $$
DECLARE
    result record;
BEGIN
    IF agg_type = 'count' THEN
        FOR result IN
            EXECUTE format('SELECT %I AS value, COUNT(*) AS cnt FROM %I GROUP BY %I',
                          column_name, table_name, column_name)
        LOOP
            RETURN NEXT result;
        END LOOP;
    ELSIF agg_type = 'sum' THEN
        FOR result IN
            EXECUTE format('SELECT %I AS value, SUM(%I) AS total FROM %I GROUP BY %I',
                          column_name, column_name, table_name, column_name)
        LOOP
            RETURN NEXT result;
        END LOOP;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Использование
SELECT * FROM aggregate_column('orders', 'ship_country', 'count')
AS (country text, count int);
```

---

## 4. RETURNS TABLE (column_name data_type, ...)

Возвращает таблицу с явно указанными столбцами.

### Пример 1: Агрегация с вычисляемыми столбцами

```sql
CREATE OR REPLACE FUNCTION get_customer_stats()
RETURNS TABLE(
    customer_id int,
    company_name text,
    order_count bigint,
    total_spent numeric,
    avg_order_value numeric
) AS $$
    SELECT
        c.customer_id,
        c.company_name,
        COUNT(o.order_id) AS order_count,
        COALESCE(SUM(o.freight), 0) AS total_spent,
        CASE
            WHEN COUNT(o.order_id) > 0
            THEN COALESCE(SUM(o.freight), 0) / COUNT(o.order_id)
            ELSE 0
        END AS avg_order_value
    FROM customers c
    LEFT JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_id, c.company_name;
$$ LANGUAGE SQL;

-- Использование
SELECT * FROM get_customer_stats();

-- Фильтрация результатов
SELECT * FROM get_customer_stats() WHERE order_count > 10;
```

### Пример 2: Функция с параметрами и сложной логикой

```sql
CREATE OR REPLACE FUNCTION get_orders_in_period(
    start_date date,
    end_date date,
    min_amount numeric
)
RETURNS TABLE(
    order_id int,
    order_date date,
    customer_name text,
    total_amount numeric,
    days_to_ship int
) AS $$
    SELECT
        o.order_id,
        o.order_date,
        c.company_name AS customer_name,
        SUM(od.unit_price * od.quantity * (1 - od.discount)) AS total_amount,
        EXTRACT(DAY FROM o.shipped_date - o.order_date)::int AS days_to_ship
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    JOIN order_details od ON o.order_id = od.order_id
    WHERE o.order_date BETWEEN start_date AND end_date
    GROUP BY o.order_id, o.order_date, c.company_name, o.shipped_date
    HAVING SUM(od.unit_price * od.quantity * (1 - od.discount)) >= min_amount;
$$ LANGUAGE SQL;

-- Использование
SELECT * FROM get_orders_in_period('1996-01-01', '1996-12-31', 1000);
```

### Пример 3: Функция с OUT-параметрами внутри TABLE

```sql
CREATE OR REPLACE FUNCTION get_employee_hierarchy(emp_id int)
RETURNS TABLE(
    level int,
    employee_id int,
    employee_name text,
    manager_name text
) AS $$
    WITH RECURSIVE hierarchy AS (
        SELECT
            1 AS level,
            e.emp_id,
            e.name AS emp_name,
            m.name AS mgr_name
        FROM employees e
        LEFT JOIN employees m ON e.manager_id = m.emp_id
        WHERE e.emp_id = emp_id

        UNION ALL

        SELECT
            h.level + 1,
            e.emp_id,
            e.name,
            m.name
        FROM employees e
        JOIN hierarchy h ON e.manager_id = h.employee_id
        LEFT JOIN employees m ON e.manager_id = m.emp_id
    )
    SELECT level, employee_id, employee_name, manager_name
    FROM hierarchy;
$$ LANGUAGE SQL;

-- Использование
SELECT * FROM get_employee_hierarchy(1);
```

---

## 5. Возврат через OUT-параметры

OUT-параметры позволяют определить структуру результата без явного указания RETURNS TABLE.

### Пример 1: Простая функция с OUT-параметрами

```sql
CREATE OR REPLACE FUNCTION get_order_summary(
    IN order_id int,
    OUT customer_name text,
    OUT order_date date,
    OUT total_amount numeric,
    OUT item_count int
) AS $$
    SELECT
        c.company_name,
        o.order_date,
        SUM(od.unit_price * od.quantity * (1 - od.discount)),
        COUNT(od.order_detail_id)
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    JOIN order_details od ON o.order_id = od.order_id
    WHERE o.order_id = order_id
    GROUP BY c.company_name, o.order_date;
$$ LANGUAGE SQL;

-- Использование
SELECT * FROM get_order_summary(10248);
-- Возвращает: customer_name, order_date, total_amount, item_count

-- Можно использовать в JOIN
SELECT os.*, o.ship_country
FROM get_order_summary(10248) os
JOIN orders o ON o.order_id = 10248;
```

### Пример 2: Функция с несколькими OUT-параметрами для статистики

```sql
CREATE OR REPLACE FUNCTION get_department_stats(
    IN dept_id int,
    OUT dept_name text,
    OUT employee_count int,
    OUT avg_salary numeric,
    OUT max_salary numeric,
    OUT min_salary numeric
) AS $$
    SELECT
        d.department_name,
        COUNT(e.emp_id),
        AVG(e.salary),
        MAX(e.salary),
        MIN(e.salary)
    FROM departments d
    LEFT JOIN employees e ON d.department_id = e.department_id
    WHERE d.department_id = dept_id
    GROUP BY d.department_name;
$$ LANGUAGE SQL;

-- Использование
SELECT * FROM get_department_stats(5);

-- Множественные вызовы
SELECT
    (get_department_stats(1)).*,
    (get_department_stats(2)).*;
```

### Пример 3: OUT-параметры с массивами

```sql
CREATE OR REPLACE FUNCTION get_customer_orders(
    IN cust_id int,
    OUT order_ids int[],
    OUT order_dates date[],
    OUT total_count int
) AS $$
    SELECT
        ARRAY_AGG(o.order_id ORDER BY o.order_date),
        ARRAY_AGG(o.order_date ORDER BY o.order_date),
        COUNT(*)
    FROM orders o
    WHERE o.customer_id = cust_id;
$$ LANGUAGE SQL;

-- Использование
SELECT * FROM get_customer_orders(1);
-- Возвращает: order_ids (массив), order_dates (массив), total_count

-- Доступ к элементам массива
SELECT
    (get_customer_orders(1)).order_ids[1] AS first_order_id,
    (get_customer_orders(1)).total_count;
```

### Пример 4: Комбинация IN и OUT параметров

```sql
CREATE OR REPLACE FUNCTION calculate_metrics(
    IN start_date date,
    IN end_date date,
    IN region text,
    OUT total_orders int,
    OUT total_revenue numeric,
    OUT avg_order_value numeric,
    OUT unique_customers int
) AS $$
    SELECT
        COUNT(DISTINCT o.order_id),
        SUM(od.unit_price * od.quantity * (1 - od.discount)),
        AVG(od.unit_price * od.quantity * (1 - od.discount)),
        COUNT(DISTINCT o.customer_id)
    FROM orders o
    JOIN order_details od ON o.order_id = od.order_id
    WHERE o.order_date BETWEEN start_date AND end_date
    AND o.ship_region = region;
$$ LANGUAGE SQL;

-- Использование
SELECT * FROM calculate_metrics('1996-01-01', '1996-12-31', 'SP');

-- Можно присваивать переменным в PL/pgSQL
DO $$
DECLARE
    v_orders int;
    v_revenue numeric;
    v_avg numeric;
    v_customers int;
BEGIN
    SELECT * INTO v_orders, v_revenue, v_avg, v_customers
    FROM calculate_metrics('1996-01-01', '1996-12-31', 'SP');

    RAISE NOTICE 'Orders: %, Revenue: %, Avg: %, Customers: %',
                 v_orders, v_revenue, v_avg, v_customers;
END;
$$;
```

---

## Сравнение подходов

| Подход              | Когда использовать                         | Преимущества                        | Недостатки                           |
| ------------------- | ------------------------------------------ | ----------------------------------- | ------------------------------------ |
| **SETOF data_type** | Возврат одного типа значений               | Простота, удобно для списков        | Только один столбец                  |
| **SETOF table**     | Возврат всех столбцов существующей таблицы | Не нужно перечислять столбцы        | Зависимость от структуры таблицы     |
| **SETOF record**    | Динамическая структура результата          | Гибкость                            | Нужно указывать структуру при вызове |
| **RETURNS TABLE**   | Явное определение структуры                | Читаемость, независимость от таблиц | Нужно перечислять все столбцы        |
| **OUT-параметры**   | Альтернатива RETURNS TABLE                 | Компактность для простых случаев    | Менее явно, чем TABLE                |

Все подходы возвращают набор строк и могут использоваться в `FROM` clause как виртуальные таблицы.
