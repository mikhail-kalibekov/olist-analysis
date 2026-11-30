-- Задача 4. Отчёт для руководства · Продажи в DataLens
--
-- Вопрос
-- Вопрос: как меняются оборот, число заказов и средний чек, за счёт чего
--   растёт GMV и сохраняется ли эта картина в отдельных штатах?
--
-- Данные и метрики
-- Выгрузка: одна строка на доставленный заказ с января 2017 по август 2018
--   включительно. Период определяется по дате покупки, штат — по покупателю.
--   Платежи суммируются до уровня заказа. LEFT JOIN сохраняет доставленные
--   заказы без записи о платеже. GMV — сумма платежей покупателей в R$.
--
-- Сравнение в DataLens
-- DataLens: средний чек = GMV / число доставленных заказов. Для YoY
--   сопоставляются одинаковые месяцы 2018 и 2017 годов. Для сравнения
--   итогов берётся январь–август каждого года. Есть фильтр по штату.
--
-- Вывод
-- Вывод: за январь–август GMV вырос на 143,3%, число заказов — на 139,9%,
--   средний чек — на 1,4%. Рост оборота обеспечило число заказов.
--   В SP картина похожа: помесячный YoY GMV — от +81,9% до +833,4%,
--   заказов — от +76,0% до +951,2%, среднего чека — от −11,2% до +6,5%.
--   Высокие январские темпы по всем штатам связаны с низкой базой 2017 года.

WITH unique_payments AS (
	SELECT
		order_id,
		sum(payment_value) AS payment_value
	FROM payments
	GROUP BY order_id
)

SELECT
	o.order_id, c.customer_unique_id, o.order_status, o.order_purchase_timestamp,
	--date_trunc('day', o.order_purchase_timestamp) AS purchase_date, -- на уровне дашборда
	--date_trunc('month', o.order_purchase_timestamp) AS purchase_month, -- на уровне дашборда
	p.payment_value, c.customer_state
FROM orders o
LEFT JOIN unique_payments p ON p.order_id = o.order_id 
LEFT JOIN customers c ON c.customer_id = o.customer_id
WHERE o.order_status = 'delivered' 
	AND date_trunc('month', o.order_purchase_timestamp) >= '2017-01-01' 
	AND date_trunc('month', o.order_purchase_timestamp) <= '2018-08-01' 




