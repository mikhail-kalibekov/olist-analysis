-- Задача 4. Отчёт для руководства · Повторные покупки в DataLens
--
-- Вопрос
-- Вопрос: как часто покупатели возвращаются и стоит ли выделять бюджет
--   на удержание?
--
-- Когорты и период наблюдения
-- Источники: v_first_customers и v_customer_orders из задачи 2.
--   Покупатель — customer_unique_id. Когорта — месяц первой доставленной
--   покупки. При подсчёте активности первый заказ входит в M0, а из
--   последующих учитываются заказы с интервалом от предыдущего не менее суток.
-- Выгрузка: одна строка на когорту и календарный месяц жизни (M0–M12).
--   M1 — календарный месяц после месяца первой покупки. users_count — число
--   уникальных активных покупателей. 0 означает, что активности не было,
--   NULL — что месяц лежит за пределами наблюдения (август 2018).
--
-- Расчёт в DataLens
-- DataLens: retention = users_count / размер когорты. Знаменатель берётся
--   из M0 для каждой когорты до фильтрации по lifetime, поэтому при скрытии
--   M0 или выборе отдельных месяцев база сравнения сохраняется.
--
-- Вывод и рекомендация
-- Вывод: максимальный M1 — 0,72% у когорты октября 2017 года. В сентябре
--   было 0,70%, в августе — 0,69%. По расчёту LTV из задачи 2, 96–98%
--   12-месячного GMV когорт 2017 года с полным окном наблюдения приходится
--   на месяц первой покупки. Пока стоит отложить масштабную программу
--   удержания и оценить потенциальный эффект и стоимость небольшого теста.

WITH 
lifetime_full AS (
	SELECT generate_series(0, 12) AS lifetime
),
cohort_full AS (
	SELECT DISTINCT cohort_month 
	FROM v_first_customers
	WHERE cohort_month >= '2017-01-01'
),
cohort_grid AS (
	SELECT cohort_month, lifetime 
	FROM lifetime_full CROSS JOIN cohort_full
),

user_activity AS(
	SELECT 
		c.customer_unique_id, f.cohort_month,
		DATE_TRUNC('month', c.order_purchase_timestamp) AS active_month
	FROM v_customer_orders c
	JOIN v_first_customers f ON c.customer_unique_id = f.customer_unique_id
	WHERE c.first_order_date >= '2017-01-01' AND (rn = 1 OR date_dif > INTERVAL '0 days') -- Нам важно отследить возвращаемость клиентов. Поэтому заказы, которые сделаны менее чем через сутки считаем как тот же заказ
),
cohort_lifetime AS (
	SELECT 
		customer_unique_id, cohort_month, active_month,
		(EXTRACT(YEAR FROM active_month) - EXTRACT(YEAR FROM cohort_month))*12 + (EXTRACT(MONTH FROM active_month) - EXTRACT(MONTH FROM cohort_month)) AS lifetime
	FROM user_activity 
),
cohort_sizes_1 AS (
	SELECT 
		cohort_month, lifetime,
		COUNT(DISTINCT customer_unique_id) AS users_count
	FROM cohort_lifetime
	GROUP BY cohort_month, lifetime
),
cohort_sizes AS (
	SELECT 
		g.cohort_month, 
		g.lifetime, 
		CASE 
			WHEN g.cohort_month + g.lifetime * INTERVAL '1 month' > '2018-08-01' THEN NULL 
			ELSE COALESCE(c.users_count, 0) 
		END AS users_count
	FROM cohort_grid g
	LEFT JOIN cohort_sizes_1 c ON c.cohort_month = g.cohort_month AND g.lifetime  = c.lifetime 
)

SELECT * FROM cohort_sizes