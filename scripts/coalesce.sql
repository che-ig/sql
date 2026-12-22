SELECT *
FROM orders
LIMIT 10;

SELECT order_id, order_date, COALESCE(ship_region, 'unknown') AS ship_region
FROM orders
LIMIT 10;

SELECT *
FROM employees;

SELECT last_name, first_name, COALESCE(region, 'N/A') as region
FROM employees;

SELECT contact_name, COALESCE(NULLIF(city, ''), 'Unknown') AS city
FROM customers;
----------------
CREATE TABLE budgets
(
    dept            serial,
    current_year    decimal,
    previous_year   decimal
);

INSERT INTO budgets (current_year, previous_year) VALUES (100000, 150000);
INSERT INTO budgets (current_year, previous_year) VALUES (NULL, 300000);
INSERT INTO budgets (current_year, previous_year) VALUES (0, 100000);
INSERT INTO budgets (current_year, previous_year) VALUES (NULL, 150000);
INSERT INTO budgets (current_year, previous_year) VALUES (300000, 250000);
INSERT INTO budgets (current_year, previous_year) VALUES (170000, 170000);
INSERT INTO budgets (current_year, previous_year) VALUES (150000, null);

SELECT dept,
    COALESCE(TO_CHAR(NULLIF(current_year, previous_year), 'FM99999999'), 'Same as last year') as budget
FROM budgets
WHERE current_year IS NOT NULL;


SELECT contact_name, city, country
FROM customers
ORDER BY contact_name,
(
    CASE WHEN city IS NULL THEN country
         ELSE city
    END
);


SELECT product_name, unit_price,
CASE WHEN unit_price >= 100 THEN 'too expenssive'
     WHEN unit_price >= 50 AND unit_price < 100 THEN 'average'
     ELSE 'low price'
END AS price
FROM products
ORDER BY unit_price DESC;


SELECT DISTINCT contact_name, COALESCE(order_id::text, 'no orders')
FROM customers
LEFT JOIN orders USING(customer_id)
WHERE order_id IS NULL;


SELECT CONCAT(last_name, ' ', first_name), COALESCE(NULLIF(title, 'Sales Representative'), 'Sales Stuff')
FROM employees;
