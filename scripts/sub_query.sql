SELECT company_name
FROM suppliers
WHERE country IN (SELECT DISTINCT country
                  FROM customers);

SELECT DISTINCT suppliers.company_name
FROM suppliers
JOIN customers USING(country);

SELECT category_name, SUM(units_in_stock)
FROM products
INNER JOIN categories USING(category_id)
GROUP BY category_name
ORDER BY SUM(units_in_stock) DESC
LIMIT (SELECT MIN(product_id) + 4 FROM products);

SELECT product_name, units_in_stock
FROM products
WHERE units_in_stock > (SELECT AVG(units_in_stock)
                        FROM products)
ORDER BY units_in_stock;                

------
SELECT customer_id, SUM(freight) AS freight_sum
FROM orders
INNER JOIN (SELECT customer_id, AVG(freight) AS freight_avg
            FROM orders
            GROUP BY customer_id) oa
USING(customer_id)
WHERE freight > freight_avg AND shipped_date BETWEEN '1996-07-16' AND '1996-07-31'
GROUP BY customer_id
ORDER BY freight_sum;


WITH customer_avg AS (
    SELECT customer_id, AVG(freight) AS freight_avg
    FROM orders
    GROUP BY customer_id
)
SELECT o.customer_id, SUM(o.freight) AS freight_sum
FROM orders o
INNER JOIN customer_avg ca USING(customer_id)
WHERE o.freight > ca.freight_avg 
  AND o.shipped_date BETWEEN '1996-07-16' AND '1996-07-31'
GROUP BY o.customer_id
ORDER BY freight_sum;


SELECT customer_id, SUM(freight) AS freight_sum
FROM (
    SELECT 
        customer_id,
        freight,
        shipped_date,
        AVG(freight) OVER (PARTITION BY customer_id) AS freight_avg
    FROM orders
) subquery
WHERE freight > freight_avg 
  AND shipped_date BETWEEN '1996-07-16' AND '1996-07-31'
GROUP BY customer_id
ORDER BY freight_sum;
------

SELECT customer_id, ship_country, order_price
FROM orders
JOIN (SELECT order_id, SUM(unit_price * quantity - unit_price * quantity * discount) AS order_price
      FROM order_details
      GROUP BY order_id) AS od
USING(order_id)
WHERE ship_country IN ('Argentina', 'Bolivia', 'Brazil', 'Chile', 'Colombia',
                       'Ecuador', 'Guyana', 'Paraguay', 'Peru', 'Suriname', 'Uruguay', 'Venezuela')
AND order_date >= '1997-09-01'
ORDER BY order_price DESC
LIMIT 3;
