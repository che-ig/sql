# Подробное описание DDL-команд SQL

## 1. CREATE TABLE — создание таблицы

**Описание:** Команда `CREATE TABLE` создаёт новую таблицу в базе данных с определённой структурой столбцов, типами данных и ограничениями. Это фундаментальная команда для определения схемы хранения данных.

**Полный синтаксис:**
```sql
CREATE TABLE [IF NOT EXISTS] schema_name.table_name (
    column_name data_type [column_constraint],
    ...
    [table_constraint],
    ...
);
```

**Типы данных в PostgreSQL:**
- **Числовые:** `INT`, `BIGINT`, `SMALLINT`, `NUMERIC(p,s)`, `REAL`, `DOUBLE PRECISION`
- **Строковые:** `VARCHAR(n)`, `CHAR(n)`, `TEXT`
- **Дата/время:** `DATE`, `TIME`, `TIMESTAMP`, `INTERVAL`
- **Логические:** `BOOLEAN`
- **Другие:** `UUID`, `JSON`, `JSONB`, `ARRAY`, `ENUM`

**Ограничения столбцов:**
- `PRIMARY KEY` — уникальный идентификатор строки (неявно создаёт UNIQUE + NOT NULL)
- `NOT NULL` — запрет NULL-значений
- `UNIQUE` — уникальность значения в столбце
- `DEFAULT value` — значение по умолчанию
- `CHECK (condition)` — проверочное ограничение
- `REFERENCES table(column)` — внешний ключ

**Пример с полным набором ограничений:**
```sql
CREATE TABLE employees (
    employee_id SERIAL PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    phone VARCHAR(20) CHECK (phone ~ '^\+?[0-9\s\-]+$'),
    hire_date DATE DEFAULT CURRENT_DATE,
    salary NUMERIC(10, 2) CHECK (salary >= 0),
    department_id INT REFERENCES departments(department_id) ON DELETE SET NULL,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);
```

**Табличные ограничения** (применяются к нескольким столбцам):
```sql
CREATE TABLE order_items (
    order_id INT,
    product_id INT,
    quantity INT NOT NULL,
    unit_price NUMERIC(10, 2) NOT NULL,
    PRIMARY KEY (order_id, product_id),  -- составной первичный ключ
    CHECK (quantity > 0 AND unit_price >= 0),
    FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);
```

**Наследование таблиц** (специфично для PostgreSQL):
```sql
CREATE TABLE person (
    id INT PRIMARY KEY,
    name VARCHAR(100)
);

CREATE TABLE employee (
    salary NUMERIC(10, 2)
) INHERITS (person);
```

**Временные таблицы:**
```sql
-- Существует только в рамках сессии
CREATE TEMPORARY TABLE temp_data (
    id INT,
    value TEXT
);

-- Существует только в рамках транзакции
CREATE TEMPORARY TABLE temp_transaction (
    id INT
) ON COMMIT DROP;
```

---

## 2. CREATE INDEX — создание индекса

**Описание:** Индекс — это структура данных, которая ускоряет поиск строк в таблице по определённым столбцам. Индексы работают аналогично указателю в книге: вместо полного сканирования таблицы (Seq Scan) база данных использует индекс для быстрого нахождения нужных строк.

**Типы индексов в PostgreSQL:**

### B-tree (по умолчанию)
Подходит для операций сравнения: `=`, `<`, `>`, `<=`, `>=`, `BETWEEN`, `IN`.
```sql
CREATE INDEX idx_employees_email ON employees(email);
```

### Hash
Только для операций равенства (`=`). Менее эффективен, чем B-tree.
```sql
CREATE INDEX idx_hash ON table_name USING hash(column_name);
```

### GiST (Generalized Search Tree)
Для геометрических данных, полнотекстового поиска, диапазонов.
```sql
CREATE INDEX idx_location ON places USING gist(coordinates);
```

### GIN (Generalized Inverted Index)
Для массивов, JSONB, полнотекстового поиска.
```sql
CREATE INDEX idx_tags ON articles USING gin(tags);
CREATE INDEX idx_json ON documents USING gin(data);
```

### BRIN (Block Range Index)
Для больших таблиц с упорядоченными данными (например, временные ряды).
```sql
CREATE INDEX idx_date_brin ON events USING brin(event_date);
```

**Составные индексы** (несколько столбцов):
```sql
-- Порядок столбцов важен! Сначала столбцы с точным совпадением, затем диапазоны
CREATE INDEX idx_orders_customer_date ON orders(customer_id, order_date);
```

**Уникальные индексы:**
```sql
CREATE UNIQUE INDEX idx_unique_email ON employees(email);
```

**Частичные индексы** (индексируется только часть строк):
```sql
-- Индекс только для активных сотрудников
CREATE INDEX idx_active_employees ON employees(department_id) 
WHERE active = true;

-- Индекс для заказов за последний год
CREATE INDEX idx_recent_orders ON orders(order_date) 
WHERE order_date >= CURRENT_DATE - INTERVAL '1 year';
```

**Индексы с выражениями:**
```sql
-- Индекс по результату функции (регистронезависимый поиск)
CREATE INDEX idx_lower_email ON employees(LOWER(email));

-- Индекс по длине строки
CREATE INDEX idx_name_length ON employees(LENGTH(last_name));
```

**Параметры создания индекса:**
```sql
CREATE INDEX CONCURRENTLY idx_large_table ON large_table(column_name);
-- CONCURRENTLY позволяет создавать индекс без блокировки таблицы
```

**Когда создавать индексы:**
- Столбцы часто используются в `WHERE`, `JOIN`, `ORDER BY`
- Таблица большая и запросы медленные
- Столбцы имеют высокую селективность (много уникальных значений)

**Когда НЕ создавать индексы:**
- Таблица маленькая (менее 1000 строк)
- Столбец часто обновляется (индекс замедляет UPDATE/INSERT)
- Столбец имеет низкую селективность (например, `BOOLEAN` с равномерным распределением)

---

## 3. CREATE VIEW — создание представления

**Описание:** Представление (VIEW) — это виртуальная таблица, основанная на результате SELECT-запроса. Представление не хранит данные физически, а каждый раз выполняет запрос при обращении к нему.

**Преимущества представлений:**
- Упрощение сложных запросов
- Ограничение доступа к данным (безопасность)
- Абстракция структуры таблицы
- Обратная совместимость при изменении схемы

**Синтаксис:**
```sql
CREATE [OR REPLACE] [TEMP | TEMPORARY] VIEW view_name [(column_list)] AS
SELECT ...;
```

**Примеры:**

### Простое представление
```sql
CREATE VIEW active_employees AS
SELECT employee_id, first_name, last_name, department_id
FROM employees
WHERE active = true;
```

### Представление с JOIN
```sql
CREATE VIEW employee_details AS
SELECT 
    e.employee_id,
    e.first_name || ' ' || e.last_name AS full_name,
    d.department_name,
    e.salary
FROM employees e
JOIN departments d ON e.department_id = d.department_id;
```

### Представление с агрегацией
```sql
CREATE VIEW monthly_sales AS
SELECT 
    DATE_TRUNC('month', order_date) AS month,
    COUNT(*) AS order_count,
    SUM(total_amount) AS total_sales,
    AVG(total_amount) AS avg_sale
FROM orders
GROUP BY DATE_TRUNC('month', order_date);
```

### Представление с параметрами (через функцию)
```sql
-- Представления не принимают параметры, но можно использовать функцию
CREATE FUNCTION get_orders_by_country(country VARCHAR)
RETURNS TABLE(order_id INT, order_date DATE, total NUMERIC) AS $$
    SELECT order_id, order_date, total_amount
    FROM orders
    WHERE ship_country = country;
$$ LANGUAGE SQL;
```

**Обновляемые представления:**
```sql
-- Простые представления можно обновлять
CREATE VIEW active_employees AS
SELECT employee_id, first_name, last_name
FROM employees
WHERE active = true;

-- Это обновит базовую таблицу
UPDATE active_employees SET last_name = 'Smith' WHERE employee_id = 1;
```

**Представления с CHECK OPTION:**
```sql
CREATE VIEW high_salary_employees AS
SELECT employee_id, salary
FROM employees
WHERE salary > 50000
WITH CHECK OPTION;

-- Ошибка: попытка вставить строку, не удовлетворяющую условию
INSERT INTO high_salary_employees VALUES (100, 40000);
```

**Материализованные представления** (данные хранятся физически):
```sql
CREATE MATERIALIZED VIEW sales_summary AS
SELECT 
    product_id,
    SUM(quantity) AS total_sold,
    SUM(revenue) AS total_revenue
FROM order_details
GROUP BY product_id;

-- Данные нужно обновлять вручную
REFRESH MATERIALIZED VIEW sales_summary;

-- Обновление без блокировки чтения (PostgreSQL 9.4+)
REFRESH MATERIALIZED VIEW CONCURRENTLY sales_summary;
-- Требует UNIQUE INDEX
CREATE UNIQUE INDEX idx_sales_summary ON sales_summary(product_id);
```

---

## 4. CREATE SCHEMA — создание схемы

**Описание:** Схема — это пространство имён в базе данных, которое содержит таблицы, представления, индексы, функции и другие объекты. Схемы позволяют логически группировать объекты и избегать конфликтов имён.

**Зачем нужны схемы:**
- Организация объектов по функциональности
- Разделение прав доступа
- Избегание конфликтов имён
- Мультитенантные приложения

**Синтаксис:**
```sql
CREATE SCHEMA [IF NOT EXISTS] schema_name [AUTHORIZATION user_name];
```

**Примеры:**

### Создание схемы
```sql
CREATE SCHEMA sales;
CREATE SCHEMA hr AUTHORIZATION hr_admin;
```

### Создание объектов в схеме
```sql
CREATE TABLE sales.orders (
    order_id INT PRIMARY KEY,
    order_date DATE
);

CREATE TABLE hr.employees (
    employee_id INT PRIMARY KEY,
    name VARCHAR(100)
);
```

### Поиск по схемам (search_path)
```sql
-- Показать текущий путь поиска
SHOW search_path;

-- Установить путь поиска
SET search_path TO sales, public;

-- Теперь можно обращаться к таблицам без указания схемы
SELECT * FROM orders;  -- ищет в sales.orders, затем в public.orders
```

### Права доступа к схемам
```sql
GRANT USAGE ON SCHEMA sales TO analyst;
GRANT CREATE ON SCHEMA sales TO developer;
REVOKE ALL ON SCHEMA sales FROM public;
```

### Удаление схемы
```sql
DROP SCHEMA sales;  -- ошибка, если схема не пуста
DROP SCHEMA sales CASCADE;  -- удалит схему и все объекты в ней
```

---

## 5. CREATE SEQUENCE — создание последовательности

**Описание:** Последовательность — это объект базы данных, который генерирует уникальные числовые значения по заданному алгоритму. Обычно используется для создания первичных ключей.

**Синтаксис:**
```sql
CREATE SEQUENCE sequence_name
    [AS data_type]
    [START WITH start]
    [INCREMENT BY increment]
    [MINVALUE min | NO MINVALUE]
    [MAXVALUE max | NO MAXVALUE]
    [CACHE cache]
    [CYCLE | NO CYCLE];
```

**Примеры:**

### Базовая последовательность
```sql
CREATE SEQUENCE order_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;
```

### Использование в таблице
```sql
CREATE TABLE orders (
    order_id INT PRIMARY KEY DEFAULT nextval('order_id_seq'),
    order_date DATE
);
```

### SERIAL (сокращённая запись)
```sql
-- SERIAL автоматически создаёт последовательность
CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    order_date DATE
);

-- Эквивалентно:
CREATE SEQUENCE orders_order_id_seq;
CREATE TABLE orders (
    order_id INT PRIMARY KEY DEFAULT nextval('orders_order_id_seq'),
    order_date DATE
);
```

### Получение значений последовательности
```sql
-- Следующее значение
SELECT nextval('order_id_seq');

-- Текущее значение (в текущей сессии)
SELECT currval('order_id_seq');

-- Последнее значение (независимо от сессии)
SELECT lastval();
```

### Изменение последовательности
```sql
ALTER SEQUENCE order_id_seq RESTART WITH 1000;
ALTER SEQUENCE order_id_seq INCREMENT BY 10;
```

### Удаление последовательности
```sql
DROP SEQUENCE order_id_seq;
```

**Параметры:**
- **START WITH** — начальное значение (по умолчанию 1)
- **INCREMENT BY** — шаг (может быть отрицательным для убывания)
- **MINVALUE/MAXVALUE** — границы диапазона
- **CACHE** — количество значений, кэшируемых в памяти (ускоряет генерацию)
- **CYCLE** — начинать заново после достижения максимума

---

## 6. CREATE DATABASE — создание базы данных

**Описание:** Команда создаёт новую базу данных — изолированное хранилище со своей схемой, таблицами и настройками.

**Синтаксис:**
```sql
CREATE DATABASE database_name
    [WITH 
        [OWNER [=] user_name]
        [TEMPLATE [=] template]
        [ENCODING [=] encoding]
        [LC_COLLATE [=] lc_collate]
        [LC_CTYPE [=] lc_ctype]
        [TABLESPACE [=] tablespace]
        [CONNECTION LIMIT [=] connlimit]];
```

**Примеры:**

### Базовое создание
```sql
CREATE DATABASE company_db;
```

### С параметрами
```sql
CREATE DATABASE company_db
    WITH 
    OWNER = postgres
    ENCODING = 'UTF8'
    LC_COLLATE = 'ru_RU.UTF-8'
    LC_CTYPE = 'ru_RU.UTF-8'
    TABLESPACE = pg_default
    CONNECTION LIMIT = 100;
```

### Из шаблона
```sql
-- Копирование структуры из существующей БД
CREATE DATABASE new_db TEMPLATE existing_db;
```

### Ограничение подключений
```sql
CREATE DATABASE test_db CONNECTION LIMIT 10;
```

**Параметры:**
- **OWNER** — владелец базы данных
- **ENCODING** — кодировка символов (UTF8, LATIN1 и т.д.)
- **LC_COLLATE** — правила сортировки строк
- **LC_CTYPE** — правила классификации символов
- **TABLESPACE** — файловое хранилище для данных
- **CONNECTION LIMIT** — максимальное количество одновременных подключений

**Управление базами данных:**
```sql
-- Показать все базы данных
\l  -- в psql
SELECT datname FROM pg_database;

-- Удалить базу данных
DROP DATABASE company_db;

-- Переименовать базу данных
ALTER DATABASE company_db RENAME TO new_company_db;

-- Изменить владельца
ALTER DATABASE company_db OWNER TO new_owner;
```

---

## 7. ALTER TABLE — изменение таблицы

**Описание:** Команда `ALTER TABLE` модифицирует структуру существующей таблицы: добавляет/удаляет столбцы, изменяет типы данных, добавляет/удаляет ограничения.

### Добавление столбца
```sql
ALTER TABLE employees ADD COLUMN phone VARCHAR(20);
ALTER TABLE employees ADD COLUMN email VARCHAR(100) NOT NULL DEFAULT '';
```

### Удаление столбца
```sql
ALTER TABLE employees DROP COLUMN phone;
ALTER TABLE employees DROP COLUMN IF EXISTS phone;
```

### Изменение типа данных
```sql
ALTER TABLE employees ALTER COLUMN salary TYPE NUMERIC(12, 2);
ALTER TABLE employees ALTER COLUMN hire_date TYPE TIMESTAMP USING hire_date::timestamp;
```

### Переименование столбца
```sql
ALTER TABLE employees RENAME COLUMN first_name TO given_name;
```

### Переименование таблицы
```sql
ALTER TABLE employees RENAME TO staff;
```

### Добавление ограничений
```sql
-- NOT NULL
ALTER TABLE employees ALTER COLUMN email SET NOT NULL;

-- DEFAULT
ALTER TABLE employees ALTER COLUMN hire_date SET DEFAULT CURRENT_DATE;

-- CHECK
ALTER TABLE employees ADD CONSTRAINT chk_salary CHECK (salary > 0);

-- UNIQUE
ALTER TABLE employees ADD CONSTRAINT uniq_email UNIQUE (email);

-- FOREIGN KEY
ALTER TABLE employees ADD CONSTRAINT fk_department 
    FOREIGN KEY (department_id) 
    REFERENCES departments(department_id)
    ON DELETE SET NULL;

-- PRIMARY KEY
ALTER TABLE employees ADD PRIMARY KEY (employee_id);
```

### Удаление ограничений
```sql
ALTER TABLE employees DROP CONSTRAINT chk_salary;
ALTER TABLE employees DROP CONSTRAINT IF EXISTS chk_salary;
```

### Добавление/удаление NOT NULL
```sql
ALTER TABLE employees ALTER COLUMN email SET NOT NULL;
ALTER TABLE employees ALTER COLUMN phone DROP NOT NULL;
```

### Изменение значения по умолчанию
```sql
ALTER TABLE employees ALTER COLUMN hire_date SET DEFAULT CURRENT_DATE;
ALTER TABLE employees ALTER COLUMN hire_date DROP DEFAULT;
```

### Добавление комментария
```sql
COMMENT ON COLUMN employees.salary IS 'Оклад в рублях';
```

### Наследование
```sql
ALTER TABLE employee INHERIT person;
ALTER TABLE employee NO INHERIT person;
```

### Перемещение в другую схему
```sql
ALTER TABLE employees SET SCHEMA hr;
```

### Кластеризация таблицы (физическая сортировка по индексу)
```sql
ALTER TABLE employees CLUSTER ON idx_employees_department;
```

---

## 8. ALTER INDEX — изменение индекса

**Описание:** Команда позволяет переименовывать индексы, изменять их параметры и перестраивать.

**Переименование:**
```sql
ALTER INDEX idx_old RENAME TO idx_new;
```

**Перемещение в другую схему:**
```sql
ALTER INDEX idx_name SET SCHEMA new_schema;
```

**Изменение параметров хранения:**
```sql
ALTER INDEX idx_name SET (fillfactor = 70);
```

**Перестройка индекса:**
```sql
REINDEX INDEX idx_name;
REINDEX TABLE table_name;  -- перестроить все индексы таблицы
REINDEX DATABASE database_name;  -- перестроить все индексы в БД
```

---

## 9. ALTER SEQUENCE — изменение последовательности

**Описание:** Модифицирует параметры существующей последовательности.

**Синтаксис:**
```sql
ALTER SEQUENCE sequence_name
    [AS data_type]
    [INCREMENT BY increment]
    [MINVALUE min | NO MINVALUE]
    [MAXVALUE max | NO MAXVALUE]
    [RESTART [WITH start]]
    [CACHE cache]
    [CYCLE | NO CYCLE]
    [OWNED BY { table_name.column_name | NONE }];
```

**Примеры:**

### Сброс к начальному значению
```sql
ALTER SEQUENCE order_id_seq RESTART WITH 1;
```

### Изменение шага
```sql
ALTER SEQUENCE order_id_seq INCREMENT BY 10;
```

### Установка границ
```sql
ALTER SEQUENCE order_id_seq MINVALUE 1 MAXVALUE 1000000;
```

### Привязка к столбцу таблицы
```sql
ALTER SEQUENCE order_id_seq OWNED BY orders.order_id;
-- При удалении таблицы последовательность тоже удалится
```

### Отмена привязки
```sql
ALTER SEQUENCE order_id_seq OWNED BY NONE;
```

---

## 10. DROP TABLE — удаление таблицы

**Описание:** Полностью удаляет таблицу и все её данные из базы данных. Операция необратима (если не выполнена в транзакции).

**Синтаксис:**
```sql
DROP TABLE [IF EXISTS] table_name [, ...] [CASCADE | RESTRICT];
```

**Примеры:**

### Базовое удаление
```sql
DROP TABLE employees;
```

### С проверкой существования
```sql
DROP TABLE IF EXISTS employees;
```

### Удаление нескольких таблиц
```sql
DROP TABLE employees, departments, orders;
```

### Каскадное удаление
```sql
-- Удалит таблицу и все зависимые объекты (внешние ключи, представления)
DROP TABLE departments CASCADE;
```

### Ограничение (по умолчанию)
```sql
-- Ошибка, если есть зависимые объекты
DROP TABLE departments RESTRICT;
```

**Важно:**
- `DROP TABLE` удаляет таблицу и все данные без возможности восстановления (вне транзакции)
- В PostgreSQL `DROP TABLE` транзакционен — можно откатить через `ROLLBACK`
- `CASCADE` удалит все объекты, зависящие от таблицы (внешние ключи, представления, индексы)

---

## 11. DROP INDEX — удаление индекса

**Описание:** Удаляет индекс из базы данных. Данные в таблице сохраняются.

**Синтаксис:**
```sql
DROP INDEX [CONCURRENTLY] [IF EXISTS] index_name [, ...] [CASCADE | RESTRICT];
```

**Примеры:**

### Базовое удаление
```sql
DROP INDEX idx_employees_email;
```

### С проверкой существования
```sql
DROP INDEX IF EXISTS idx_employees_email;
```

### Без блокировки таблицы (PostgreSQL)
```sql
DROP INDEX CONCURRENTLY idx_large_table;
-- Позволяет удалять индекс без блокировки DML-операций
```

### Каскадное удаление
```sql
DROP INDEX idx_name CASCADE;
```

**Когда удалять индексы:**
- Индекс не используется (проверить через `pg_stat_user_indexes`)
- Индекс дублирует другой индекс
- Таблица маленькая и индекс не даёт преимущества
- Индекс замедляет операции записи

---

## 12. DROP VIEW — удаление представления

**Описание:** Удаляет представление из базы данных. Базовые таблицы не затрагиваются.

**Синтаксис:**
```sql
DROP VIEW [IF EXISTS] view_name [, ...] [CASCADE | RESTRICT];
```

**Примеры:**

### Базовое удаление
```sql
DROP VIEW active_employees;
```

### С проверкой существования
```sql
DROP VIEW IF EXISTS active_employees;
```

### Каскадное удаление
```sql
-- Удалит представление и все зависимые объекты
DROP VIEW employee_details CASCADE;
```

---

## 13. DROP SCHEMA — удаление схемы

**Описание:** Удаляет схему и все объекты в ней (таблицы, представления, функции и т.д.).

**Синтаксис:**
```sql
DROP SCHEMA [IF EXISTS] schema_name [, ...] [CASCADE | RESTRICT];
```

**Примеры:**

### Базовое удаление
```sql
DROP SCHEMA sales;
```

### Каскадное удаление
```sql
-- Удалит схему и все объекты в ней
DROP SCHEMA sales CASCADE;
```

### С проверкой существования
```sql
DROP SCHEMA IF EXISTS temp_schema;
```

**Важно:** `DROP SCHEMA` без `CASCADE` вызовет ошибку, если схема содержит объекты.

---

## 14. TRUNCATE — быстрая очистка таблицы

**Описание:** Удаляет все строки из таблицы, но сохраняет её структуру. Работает значительно быстрее, чем `DELETE FROM table`, так как не логирует удаление каждой строки.

**Синтаксис:**
```sql
TRUNCATE [TABLE] [ONLY] table_name [*] [, ...]
    [RESTART IDENTITY | CONTINUE IDENTITY]
    [CASCADE | RESTRICT];
```

**Примеры:**

### Базовая очистка
```sql
TRUNCATE TABLE employees;
```

### Очистка нескольких таблиц
```sql
TRUNCATE TABLE employees, departments, orders;
```

### Сброс последовательностей
```sql
-- Сбросит AUTO INCREMENT/SEQUENCE к начальному значению
TRUNCATE TABLE employees RESTART IDENTITY;
```

### Сохранение последовательностей
```sql
-- Последовательности не будут сброшены (по умолчанию)
TRUNCATE TABLE employees CONTINUE IDENTITY;
```

### Каскадное удаление
```sql
-- Удалит данные из таблицы и всех связанных таблиц
TRUNCATE TABLE departments CASCADE;
```

### Только родительская таблица (без наследников)
```sql
TRUNCATE TABLE ONLY parent_table;
```

**TRUNCATE vs DELETE:**

| Характеристика | TRUNCATE | DELETE |
|----------------|----------|--------|
| Скорость | Очень быстро | Медленнее |
| Условие WHERE | Нет | Да |
| Возврат строк | Нет | Да (`RETURNING`) |
| Триггеры ON DELETE | Не срабатывают | Срабатывают |
| Транзакционность | Да (можно откатить) | Да |
| Блокировка | Эксклюзивная | Строковая |
| Сброс счётчиков | Через `RESTART IDENTITY` | Нет |
| Логи | Минимальные | Полные |

**Когда использовать TRUNCATE:**
- Нужно удалить все данные из таблицы
- Таблица большая и `DELETE` работает медленно
- Не нужны триггеры ON DELETE
- Не нужно условие WHERE

**Когда использовать DELETE:**
- Нужно удалить часть строк (с условием WHERE)
- Нужны триггеры ON DELETE
- Нужно получить список удалённых строк (`RETURNING`)

---

## 15. COMMENT — добавление комментариев

**Описание:** Добавляет описания к объектам базы данных для документирования. Комментарии хранятся в системных каталогах PostgreSQL.

**Синтаксис:**
```sql
COMMENT ON object_type object_name IS 'comment_text';
COMMENT ON object_type object_name IS NULL;  -- удалить комментарий
```

**Примеры:**

### Комментарий к таблице
```sql
COMMENT ON TABLE employees IS 'Таблица сотрудников компании';
```

### Комментарий к столбцу
```sql
COMMENT ON COLUMN employees.salary IS 'Оклад сотрудника в рублях';
COMMENT ON COLUMN employees.hire_date IS 'Дата приёма на работу';
```

### Комментарий к индексу
```sql
COMMENT ON INDEX idx_employees_email IS 'Уникальный индекс по email для быстрого поиска';
```

### Комментарий к представлению
```sql
COMMENT ON VIEW active_employees IS 'Только активные сотрудники';
```

### Комментарий к функции
```sql
COMMENT ON FUNCTION calculate_salary IS 'Вычисляет итоговую зарплату с учётом бонусов';
```

### Комментарий к схеме
```sql
COMMENT ON SCHEMA sales IS 'Схема для данных отдела продаж';
```

### Удаление комментария
```sql
COMMENT ON TABLE employees IS NULL;
```

### Просмотр комментариев
```sql
-- Через psql
\d+ employees

-- Через SQL
SELECT obj_description('employees'::regclass);
SELECT col_description('employees'::regclass, 1);  -- комментарий к первому столбцу
```

**Преимущества комментариев:**
- Документирование схемы базы данных
- Помощь новым разработчикам
- Автоматическая генерация документации
- Понимание назначения объектов без изучения кода

---

## 16. GRANT / REVOKE — управление правами доступа

**Описание:** Команды управления правами доступа к объектам базы данных. `GRANT` предоставляет права, `REVOKE` отзывает.

### GRANT — предоставление прав

**Синтаксис:**
```sql
GRANT privilege [, ...] ON object_type object_name TO role [, ...] [WITH GRANT OPTION];
```

**Типы привилегий:**
- `SELECT` — чтение данных
- `INSERT` — добавление данных
- `UPDATE` — изменение данных
- `DELETE` — удаление данных
- `TRUNCATE` — очистка таблицы
- `REFERENCES` — создание внешних ключей
- `TRIGGER` — создание триггеров
- `CREATE` — создание объектов в схеме
- `CONNECT` — подключение к базе данных
- `TEMPORARY` — создание временных таблиц
- `EXECUTE` — выполнение функций
- `USAGE` — использование схемы/последовательности
- `ALL PRIVILEGES` — все права

**Примеры:**

### Права на таблицу
```sql
-- Предоставить SELECT
GRANT SELECT ON employees TO analyst;

-- Предоставить несколько прав
GRANT SELECT, INSERT, UPDATE ON orders TO sales_user;

-- Все права
GRANT ALL PRIVILEGES ON employees TO admin;
```

### Права на схему
```sql
GRANT USAGE ON SCHEMA sales TO analyst;
GRANT CREATE ON SCHEMA sales TO developer;
```

### Права на последовательность
```sql
GRANT USAGE, SELECT ON SEQUENCE order_id_seq TO app_user;
```

### Права на функцию
```sql
GRANT EXECUTE ON FUNCTION calculate_salary TO hr_user;
```

### Права на базу данных
```sql
GRANT CONNECT ON DATABASE company_db TO user1;
GRANT TEMPORARY ON DATABASE company_db TO user1;
```

### С правом передачи прав
```sql
-- Пользователь может передавать эти права другим
GRANT SELECT ON employees TO analyst WITH GRANT OPTION;
```

### Права всем пользователям
```sql
GRANT SELECT ON public.employees TO PUBLIC;
```

### REVOKE — отзыв прав

**Синтаксис:**
```sql
REVOKE [GRANT OPTION FOR] privilege [, ...] ON object_type object_name FROM role [, ...] [CASCADE | RESTRICT];
```

**Примеры:**

### Отзыв прав
```sql
REVOKE INSERT, UPDATE ON employees FROM sales_user;
```

### Отзыв всех прав
```sql
REVOKE ALL PRIVILEGES ON employees FROM user1;
```

### Отзыв с каскадом
```sql
-- Отозвать права и у всех, кому user1 передал эти права
REVOKE SELECT ON employees FROM user1 CASCADE;
```

### Отзыв права передачи
```sql
-- Пользователь сохраняет права, но не может передавать их
REVOKE GRANT OPTION FOR SELECT ON employees FROM user1;
```

### Роли и группы

**Создание роли:**
```sql
CREATE ROLE sales_team;
```

**Добавление пользователя в роль:**
```sql
GRANT sales_team TO user1, user2;
```

**Удаление из роли:**
```sql
REVOKE sales_team FROM user1;
```

**Предоставление прав роли:**
```sql
GRANT SELECT, INSERT ON orders TO sales_team;
-- Все члены роли sales_team получат эти права
```

### Просмотр прав

**Через psql:**
```sql
\dp employees  -- права на таблицу
\du  -- список ролей
```

**Через SQL:**
```sql
SELECT * FROM information_schema.table_privileges WHERE table_name = 'employees';
SELECT * FROM pg_roles;
```

### Практические рекомендации

**Принцип наименьших привилегий:**
- Предоставляйте только необходимые права
- Используйте роли для группировки прав
- Регулярно аудируйте права доступа

**Типичные роли:**
```sql
-- Только чтение
CREATE ROLE read_only;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO read_only;

-- Чтение и запись
CREATE ROLE read_write;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO read_write;

-- Администратор
CREATE ROLE admin;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO admin;
```

**Права по умолчанию для новых объектов:**
```sql
-- Автоматически предоставлять SELECT на новые таблицы роли read_only
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO read_only;
```

---

## Заключение

DDL-команды формируют структуру базы данных и являются фундаментом для работы с данными. Правильное использование DDL требует понимания:

1. **Типов данных** — выбор оптимального типа для каждого столбца
2. **Ограничений** — обеспечение целостности данных на уровне схемы
3. **Индексов** — баланс между скоростью чтения и записи
4. **Схем** — логическая организация объектов
5. **Прав доступа** — безопасность данных

В PostgreSQL DDL-команды транзакционны, что позволяет безопасно изменять структуру базы данных с возможностью отката. Это важное преимущество перед многими другими СУБД.