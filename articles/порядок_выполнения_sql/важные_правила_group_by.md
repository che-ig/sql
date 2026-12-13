```sql
SELECT ship_country, COUNT(*)
FROM orders
WHERE freight > 50
GROUP BY ship_country
ORDER BY COUNT(*) DESC
```

На изображении отображен SQL-запрос, который подсчитывает **количество заказов с высокой стоимостью доставки** (freight > 50) в разрезе стран доставки, отсортированный по убыванию количества заказов.

---

## Разбор запроса по частям

| Компонент | Описание |
|-----------|----------|
| `SELECT ship_country, COUNT(*)` | Выбор столбца страны доставки и подсчёт количества строк в каждой группе |
| `FROM orders` | Источник данных — таблица `orders` |
| `WHERE freight > 50` | Фильтрация: только заказы со стоимостью доставки больше 50 |
| `GROUP BY ship_country` | Группировка результатов по стране доставки |
| `ORDER BY COUNT(*) DESC` | Сортировка по убыванию количества заказов в каждой стране |

---

## Порядок выполнения запроса

SQL-запрос выполняется в следующей последовательности:

1. **`FROM`** — определяется таблица `orders`
2. **`WHERE`** — применяется фильтрация (`freight > 50`)
3. **`GROUP BY`** — оставшиеся строки группируются по `ship_country`
4. **`SELECT`** — для каждой группы вычисляется `COUNT(*)` и выбирается `ship_country`
5. **`ORDER BY`** — результат сортируется по убыванию количества заказов

---

## Пример результата

| ship_country | COUNT(*) |
|--------------|----------|
| USA | 45 |
| Germany | 32 |
| France | 28 |
| UK | 15 |
| Brazil | 8 |

Этот результат показывает, в каких странах больше всего заказов с высокой стоимостью доставки.

---

## Важные правила GROUP BY

### 1. Все неагрегированные столбцы должны быть в GROUP BY

Если в `SELECT` есть столбец, который не является аргументом агрегатной функции (COUNT, SUM, AVG, MIN, MAX), он **обязательно** должен быть указан в `GROUP BY`:

```sql
-- ✅ Правильно
SELECT ship_country, COUNT(*)
FROM orders
GROUP BY ship_country;

-- ❌ Неправильно — ship_city не в GROUP BY
SELECT ship_country, ship_city, COUNT(*)
FROM orders
GROUP BY ship_country;
```

### 2. WHERE фильтрует строки ДО группировки

Условие `WHERE freight > 50` применяется **до** группировки. Это означает, что заказы с freight ≤ 50 вообще не участвуют в подсчёте.

### 3. HAVING фильтрует группы ПОСЛЕ группировки

Если нужно отфильтровать сами группы (например, показать только страны с более чем 10 заказами), используется `HAVING`:

```sql
SELECT ship_country, COUNT(*)
FROM orders
WHERE freight > 50
GROUP BY ship_country
HAVING COUNT(*) > 10
ORDER BY COUNT(*) DESC;
```

---

## Различие между WHERE и HAVING

| Оператор | Когда применяется | Что фильтрует |
|----------|-------------------|---------------|
| `WHERE` | До группировки | Отдельные строки |
| `HAVING` | После группировки | Группы строк |

Пример использования обоих:

```sql
SELECT ship_country, COUNT(*) AS order_count
FROM orders
WHERE freight > 50              -- Фильтр строк: только дорогие доставки
GROUP BY ship_country
HAVING COUNT(*) > 5             -- Фильтр групп: только страны с >5 заказами
ORDER BY COUNT(*) DESC;
```

---

## Альтернативные агрегатные функции

Вместо `COUNT(*)` можно использовать другие агрегатные функции:

```sql
-- Средняя стоимость доставки по странам
SELECT ship_country, AVG(freight) AS avg_freight
FROM orders
WHERE freight > 50
GROUP BY ship_country
ORDER BY AVG(freight) DESC;

-- Общая сумма доставок по странам
SELECT ship_country, SUM(freight) AS total_freight
FROM orders
WHERE freight > 50
GROUP BY ship_country
ORDER BY SUM(freight) DESC;
```

---

