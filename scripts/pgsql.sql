CREATE OR REPLACE FUNCTION get_total_number_of_goods() RETURNS bigint AS $$
BEGIN
    RETURN sum(units_in_stock)
    FROM products;
END;
$$ LANGUAGE plpgsql

SELECT get_total_number_of_goods();


-- ==================================================================================

CREATE OR REPLACE FUNCTION get_price_boundaries(OUT max_price real, OUT min_price real) AS $$
BEGIN
    --max_price := MAX(unit_price) FROM products;
    --min_price := MIN(unit_price) FROM products;
    SELECT MAX(unit_price), MIN(unit_price)
    INTO max_price, min_price
    FROM products;
END;
$$ LANGUAGE plpgsql;

SELECT get_price_boundaries();

-- ==================================================================================

CREATE OR REPLACE FUNCTION get_sum(x int, y int, out result int) AS $$
BEGIN
    result := x + y;
    RETURN;
END;
$$ LANGUAGE plpgsql;

SELECT * FROM get_sum(2, 3);

-- ==================================================================================

DROP FUNCTION IF EXISTS get_customers_by_country;
CREATE FUNCTION get_customers_by_country(customer_country varchar) RETURNS SETOF customers AS $$
BEGIN
    -- использует query если нужно вернуть запрос (использ. при RETURNS SETOF customers )
    RETURN QUERY
    SELECT *
    FROM customers
    WHERE country = customer_country;
END;
$$ LANGUAGE plpgsql;

SELECT * FROM get_customers_by_country('USA');

-- ==================================================================================

CREATE FUNCTION get_square(ab real, bc real, ac real) RETURNS real AS $$
DECLARE
    perimeter real;
BEGIN
    perimeter = (ab + bc + ac) / 2;
    return sqrt(perimeter * (perimeter - ab) * (perimeter - bc)* (perimeter - ac));
END;
$$ LANGUAGE plpgsql;

SELECT get_square(6,6,6);

-- ==================================================================================

CREATE FUNCTION calc_middle_price() RETURNS SETOF products AS $$
DECLARE
    avg_price real;
    low_price real;
    high_price real;
BEGIN
    SELECT AVG(unit_price) INTO avg_price
    FROM products;

    low_price = avg_price * 0.75;
    high_price = avg_price * 1.25;

    RETURN QUERY
    SELECT * FROM products
    WHERE unit_price BETWEEN low_price AND high_price;
END;
$$ LANGUAGE plpgsql;

SELECT * FROM calc_middle_price();

-- ==================================================================================

CREATE FUNCTION convert_temp_to(temperature real, to_celsius bool DEFAULT true) RETURNS real AS $$
DECLARE
    result_temp real;
BEGIN
    IF to_celsius THEN
        result_temp = (5.0/9.0)*(temperature-32);
    ELSE
        result_temp = (9*temperature+(32*5))/5.0;
    END IF;

    RETURN result_temp;
END;
$$ LANGUAGE plpgsql;

SELECT convert_temp_to(80);

-- ==================================================================================

CREATE FUNCTION get_season(month_number int) RETURNS text AS $$
DECLARE
    season text;
BEGIN
    IF month_number BETWEEN 3 AND 5 THEN
        season = 'Spring';
    ELSEIF month_number BETWEEN 6 AND 8 THEN
        season = 'Summer';
    ELSEIF month_number BETWEEN 9 AND 11 THEN
        season = 'Autumn';
    ELSE
        season = 'Winter';
    END IF;

    RETURN season;
END;
$$ LANGUAGE plpgsql;

-- ==================================================================================

