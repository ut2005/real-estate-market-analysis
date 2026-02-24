/* Проект первого модуля: анализ данных для агентства недвижимости
 * Часть 2. Решаем ad hoc задачи
 *
 * Автор:Бондаренко Федор Владимирович
 * Дата:05.02.2026
*/



-- Задача 1: Время активности объявлений
WITH limits AS (
    SELECT  
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY total_area) AS total_area_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY rooms) AS rooms_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY balcony) AS balcony_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_h,
        PERCENTILE_DISC(0.01) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_l
    FROM real_estate.flats     
),
-- Найдём id объявлений, которые не содержат выбросы:
filtered_id AS(
    SELECT id
    FROM real_estate.flats  
    WHERE 
        total_area < (SELECT total_area_limit FROM limits)
        AND (rooms < (SELECT rooms_limit FROM limits) OR rooms IS NULL)
        AND (balcony < (SELECT balcony_limit FROM limits) OR balcony IS NULL)
        AND ((ceiling_height < (SELECT ceiling_height_limit_h FROM limits)
            AND ceiling_height > (SELECT ceiling_height_limit_l FROM limits)) OR ceiling_height IS NULL)
    ),
all_flats AS(
SELECT *
FROM real_estate.flats
WHERE id IN (SELECT * FROM filtered_id)
	),
flats_ad AS(
SELECT *
FROM all_flats
JOIN real_estate.advertisement a USING(id)
JOIN real_estate.city c USING(city_id)
JOIN real_estate.type t USING(type_id)
	),
flats_active_days AS(	
SELECT *, 
	CASE 
		WHEN days_exposition IS NULL 
			THEN 'non category'
		WHEN days_exposition BETWEEN 1 AND 30
			THEN 'month'
		WHEN days_exposition BETWEEN 31 AND 90
			THEN '1-3_month'
		WHEN days_exposition BETWEEN 91 AND 180
			THEN '3-6 month'
		WHEN days_exposition > 180 
			THEN '6+ month'	
	END AS active_days,
	CASE 
		WHEN city = 'Санкт-Петербург'
			THEN city 
		ELSE 'Ленинградская область'
	END AS city_type
FROM flats_ad
WHERE EXTRACT(YEAR FROM first_day_exposition) BETWEEN 2015 AND 2018
)
SELECT TYPE, city_type, active_days,
		count(id) AS count_sale, -- количество продаваемых квартир
		ROUND(avg(last_price/NULLIF(total_area, 0))::NUMERIC,0) AS avg_meter_cost,-- средняя стоимость квадратного метра
		ROUND(avg(total_area)::NUMERIC,2) AS avg_meter,-- среднюю площадь недвижимости
		percentile_cont(0.5) WITHIN GROUP(ORDER BY rooms) med_rooms,-- среднее количество комнат
		percentile_cont(0.5) WITHIN GROUP(ORDER BY NULLIF(balcony,0)) avg_balcony-- среднее количество балконов
FROM flats_active_days
GROUP BY TYPE, city_type, active_days
ORDER BY TYPE, city_type DESC, count_sale DESC;

-- Задача 2: Сезонность объявлений
-- Найдём id объявлений, которые не содержат выбросы:
WITH limits AS (
    SELECT  
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY total_area) AS total_area_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY rooms) AS rooms_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY balcony) AS balcony_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_h,
        PERCENTILE_DISC(0.01) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_l
    FROM real_estate.flats     
),
-- Найдём id объявлений, которые не содержат выбросы:
filtered_id AS(
    SELECT id
    FROM real_estate.flats  
    WHERE 
        total_area < (SELECT total_area_limit FROM limits)
        AND (rooms < (SELECT rooms_limit FROM limits) OR rooms IS NULL)
        AND (balcony < (SELECT balcony_limit FROM limits) OR balcony IS NULL)
        AND ((ceiling_height < (SELECT ceiling_height_limit_h FROM limits)
            AND ceiling_height > (SELECT ceiling_height_limit_l FROM limits)) OR ceiling_height IS NULL)
    ),
all_flats AS(
SELECT *
FROM real_estate.flats
WHERE id IN (SELECT * FROM filtered_id)
	),
flats_ad AS(
SELECT *
FROM all_flats
JOIN real_estate.advertisement a USING(id)
JOIN real_estate.city c USING(city_id)
JOIN real_estate.type t USING(type_id)
WHERE EXTRACT(YEAR FROM first_day_exposition) BETWEEN 2015 AND 2018
	AND t.TYPE='город'
	),
flats_active_days AS(	
SELECT *, 
	CASE 
		WHEN EXTRACT(MONTH FROM first_day_exposition::DATE + (days_exposition * INTERVAL '1 day')) BETWEEN 1 AND 3 
			THEN 'Зима'
		WHEN EXTRACT(MONTH FROM first_day_exposition::DATE + (days_exposition * INTERVAL '1 day')) BETWEEN 4 AND 6 
			THEN 'Весна'
		WHEN EXTRACT(MONTH FROM first_day_exposition::DATE + (days_exposition * INTERVAL '1 day')) BETWEEN 7 AND 9 
			THEN 'Лето'
		WHEN EXTRACT(MONTH FROM first_day_exposition::DATE + (days_exposition * INTERVAL '1 day')) BETWEEN 10 AND 12 
			THEN 'Осень'
		END AS seasons,
		 EXTRACT(MONTH FROM first_day_exposition::DATE + (days_exposition * INTERVAL '1 day')) AS sale_month_num,
	CASE EXTRACT(MONTH FROM first_day_exposition::DATE + (days_exposition * INTERVAL '1 day'))
        WHEN 1 THEN 'Январь'        WHEN 2 THEN 'Февраль'        WHEN 3 THEN 'Март'
        WHEN 4 THEN 'Апрель'        WHEN 5 THEN 'Май'        WHEN 6 THEN 'Июнь'
        WHEN 7 THEN 'Июль'        WHEN 8 THEN 'Август'        WHEN 9 THEN 'Сентябрь'
        WHEN 10 THEN 'Октябрь'        WHEN 11 THEN 'Ноябрь'        WHEN 12 THEN 'Декабрь'
    END as sale_month,
     EXTRACT(MONTH FROM first_day_exposition) AS first_month_num,
    CASE EXTRACT(MONTH FROM first_day_exposition)
        WHEN 1 THEN 'Январь'        WHEN 2 THEN 'Февраль'        WHEN 3 THEN 'Март'
        WHEN 4 THEN 'Апрель'        WHEN 5 THEN 'Май'        WHEN 6 THEN 'Июнь'
        WHEN 7 THEN 'Июль'        WHEN 8 THEN 'Август'        WHEN 9 THEN 'Сентябрь'
        WHEN 10 THEN 'Октябрь'        WHEN 11 THEN 'Ноябрь'        WHEN 12 THEN 'Декабрь'
    END as first_month,
	CASE 
		WHEN city = 'Санкт-Петербург'
			THEN 'Санкт-Петербург' 
		ELSE 'Ленинградская область'
	END AS city_type
FROM flats_ad
),
f_month AS(
    SELECT
        first_month_num,
        first_month,
        COUNT(id) AS count_placing,
        ROUND(AVG(last_price/total_area)::NUMERIC, 0) AS avg_meter_cost_placing,
        ROUND(AVG(total_area)::NUMERIC, 2) AS avg_total_area_placing,
        ROUND(AVG(rooms)::NUMERIC, 2) AS avg_rooms_placing
    FROM flats_active_days
    GROUP BY first_month_num, first_month
),
s_month AS(
    SELECT
        sale_month_num,
        sale_month,
        COUNT(id) AS count_sale,
        ROUND(AVG(last_price/total_area)::NUMERIC, 0) AS avg_meter_cost_sale,
        ROUND(AVG(total_area)::NUMERIC, 2) AS avg_total_area_sale,
        ROUND(AVG(rooms)::NUMERIC, 2) AS avg_rooms_sale
    FROM flats_active_days
    WHERE sale_month IS NOT NULL
    GROUP BY sale_month_num, sale_month
)
SELECT 
    f.first_month_num "Номер месяца",
    f.first_month "Название месяца",
    f.count_placing "Кол-во публикаций",
    s.count_sale "Кол-во продаж",
    f.avg_meter_cost_placing  "Ср. цена за кв метр при публикации",
    s.avg_meter_cost_sale  "Ср. цена за кв метр при продаже",
    f.avg_total_area_placing "Ср. площадь при публикации",
    s.avg_total_area_sale "Ср. площадь при продаже"
FROM f_month f
JOIN s_month s ON f.first_month_num = s.sale_month_num
ORDER BY f.first_month_num
