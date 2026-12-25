# Почему имена совпадают и могут ли они быть разными

```sql
CREATE OR REPLACE FUNCTION get_active_customers()
RETURNS SETOF customers AS $$
    SELECT * FROM customers
    WHERE status = 'active';
$$ LANGUAGE SQL;
```

## Короткий ответ

В моём коде `customers` в `RETURNS SETOF customers` и `customers` в `SELECT * FROM customers` — это **одна и та же таблица**. Имя совпадает, потому что функция возвращает строки именно из этой таблицы.

**Но они могут быть разными.** PostgreSQL не требует, чтобы имя в `RETURNS SETOF` совпадало с именем таблицы в `SELECT`. Главное требование — **структура результата должна совпадать** с типом, указанным в `RETURNS SETOF`.

---

## Как это работает

Когда вы пишете `RETURNS SETOF customers`, PostgreSQL интерпретирует это как:

> "Функция вернёт набор строк, где каждая строка имеет **ту же структуру**, что и таблица `customers`"

Структура = набор столбцов с их типами в определённом порядке.

---

## Пример 1: Имена совпадают (как в исходном коде)

```sql
CREATE OR REPLACE FUNCTION get_active_customers()
RETURNS SETOF customers AS $$
    SELECT * FROM customers
    WHERE status = 'active';
$$ LANGUAGE SQL;
```

Здесь `RETURNS SETOF customers` и `FROM customers` — одна таблица. Структура гарантированно совпадает.

---

## Пример 2: Имена разные, но структура совпадает

```sql
-- Создаём таблицу-архив с той же структурой
CREATE TABLE customers_archive (
    customer_id int,
    company_name text,
    contact_name text,
    city text,
    status text,
    last_order_date date
);

-- Функция возвращает SETOF customers, но берёт данные из customers_archive
CREATE OR REPLACE FUNCTION get_archived_customers()
RETURNS SETOF customers AS $$
    SELECT * FROM customers_archive
    WHERE status = 'archived';
$$ LANGUAGE SQL;

-- Использование
SELECT * FROM get_archived_customers();
-- Работает, потому что структура customers_archive совпадает с customers
```

Здесь `RETURNS SETOF customers`, но `SELECT` берёт данные из `customers_archive`. Имена разные, но структура одинаковая — PostgreSQL доволен.

---

## Пример 3: RETURNS SETOF типа, SELECT из таблицы

```sql
-- Создаём пользовательский тип
CREATE TYPE customer_info AS (
    customer_id int,
    company_name text,
    city text
);

-- Таблица с дополнительной информацией
CREATE TABLE customer_details (
    customer_id int,
    company_name text,
    city text,
    phone text,
    email text
);

-- Функция возвращает SETOF customer_info (3 столбца),
-- но SELECT берёт из customer_details (5 столбцов)
CREATE OR REPLACE FUNCTION get_customer_brief()
RETURNS SETOF customer_info AS $$
    SELECT customer_id, company_name, city
    FROM customer_details;
$$ LANGUAGE SQL;

-- Использование
SELECT * FROM get_customer_brief();
-- Возвращает только 3 столбца: customer_id, company_name, city
```

Здесь `RETURNS SETOF customer_info` (тип), а `SELECT` из `customer_details` (таблица). Имена разные, но `SELECT` возвращает ровно те 3 столбца, что определены в типе `customer_info`.

---

## Пример 4: RETURNS SETOF одной таблицы, SELECT из другой с JOIN

```sql
-- Таблица заказов
CREATE TABLE orders (
    order_id int,
    customer_id int,
    order_date date,
    total_amount numeric
);

-- Функция возвращает SETOF customers,
-- но SELECT берёт данные из customers с JOIN к orders
CREATE OR REPLACE FUNCTION get_customers_with_orders()
RETURNS SETOF customers AS $$
    SELECT c.*
    FROM customers c
    INNER JOIN orders o ON c.customer_id = o.customer_id
    WHERE o.order_date >= CURRENT_DATE - INTERVAL '1 year';
$$ LANGUAGE SQL;

-- Использование
SELECT * FROM get_customers_with_orders();
-- Возвращает строки из customers, у которых есть заказы за последний год
```

Здесь `RETURNS SETOF customers`, а `SELECT` берёт `c.*` из `customers` (с JOIN к `orders`). Структура результата — все столбцы `customers`, что совпадает с `RETURNS SETOF customers`.

---

## Пример 5: Ошибка при несовпадении структуры

```sql
-- Таблица products с другой структурой
CREATE TABLE products (
    product_id int,
    product_name text,
    unit_price numeric
);

-- ОШИБКА: структура products не совпадает с customers
CREATE OR REPLACE FUNCTION wrong_example()
RETURNS SETOF customers AS $$
    SELECT * FROM products;  -- ERROR: return type mismatch
$$ LANGUAGE SQL;
```

PostgreSQL выдаст ошибку, потому что `products` имеет 3 столбца (product_id, product_name, unit_price), а `customers` — другую структуру.

---

## Пример 6: Явное приведение структуры

```sql
-- Функция возвращает SETOF customers,
-- но SELECT формирует результат вручную
CREATE OR REPLACE FUNCTION get_customers_manual()
RETURNS SETOF customers AS $$
    SELECT
        customer_id,
        company_name,
        contact_name,
        city,
        'active'::text AS status,
        CURRENT_DATE AS last_order_date
    FROM some_other_source;  -- любая таблица или представление
$$ LANGUAGE SQL;
```

Здесь `SELECT` явно перечисляет столбцы в том же порядке и с теми же типами, что и в таблице `customers`. Имя таблицы в `FROM` может быть любым.

---

## Ключевые правила

1. **`RETURNS SETOF table_name`** означает "вернуть набор строк со структурой этой таблицы".
2. **`SELECT` может брать данные откуда угодно** — из другой таблицы, представления, CTE, JOIN, подзапроса.
3. **Структура результата должна совпадать** — те же столбцы, в том же порядке, с совместимыми типами.
4. **Имена таблиц могут быть разными** — PostgreSQL проверяет типы столбцов, а не имена таблиц.

---

## Почему в моём коде имена совпадают

В примере `get_active_customers()` я использовал одну и ту же таблицу `customers` и в `RETURNS SETOF`, и в `SELECT`, потому что:

- Функция фильтрует строки из `customers` по условию
- Возвращает те же строки (с той же структурой)
- Это самый простой и понятный случай

Но если бы я хотел, например, вернуть данные из `customers_archive` или сформировать результат через JOIN, я мог бы использовать другое имя таблицы в `SELECT` — главное, чтобы структура результата совпадала с `customers`.
