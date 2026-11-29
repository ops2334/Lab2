-- Лабораторная работа №2. Создание запросов
-- Вариант 24

-- 1. Выбрать названия и цены за грамм корреспонденции, сумма измерений которых по длине, ширине и высоте превышает 30 см.
SELECT 
    ct.type_name AS "Название корреспонденции",
    ROUND(COALESCE(AVG(sc.cost) / NULLIF(AVG((ct.min_weight + ct.max_weight) / 2.0), 0), 0), 2) AS "Цена за грамм (руб.)",
    (ct.max_length + ct.max_width + ct.max_height) AS "Сумма измерений (см)"
FROM correspondence_types ct
LEFT JOIN shipping_costs sc ON ct.correspondence_type_id = sc.correspondence_type_id
WHERE (ct.max_length + ct.max_width + ct.max_height) > 30
GROUP BY ct.correspondence_type_id, ct.type_name, ct.max_length, ct.max_width, ct.max_height;

-- 2. Выбрать виды корреспонденции, где наценка за срочность (объявленную ценность) больше 50% за отправку внутри страны.
SELECT DISTINCT
    ct.correspondence_type_id,
    ct.type_name,
    ct.packaging,
    sc.sender_region,
    sc.recipient_region,
    sc.cost
FROM correspondence_types ct
JOIN shipping_costs sc ON ct.correspondence_type_id = sc.correspondence_type_id
WHERE sc.sender_region = sc.recipient_region
  AND sc.declared_value = TRUE
  AND sc.cost > (
      SELECT AVG(sc2.cost) * 1.5
      FROM shipping_costs sc2
      WHERE sc2.correspondence_type_id = ct.correspondence_type_id
        AND sc2.declared_value = FALSE
  );

-- 3. Создать таблицу, содержащую данные 2 запроса с указанием минимальных и максимальных размеров.
DROP TABLE IF EXISTS selected_correspondence;

SELECT DISTINCT
    ct.correspondence_type_id,
    ct.type_name,
    ct.packaging,
    ct.min_length,
    ct.min_width,
    ct.min_height,
    ct.max_length,
    ct.max_width,
    ct.max_height,
    sc.sender_region,
    sc.recipient_region,
    sc.cost
INTO selected_correspondence
FROM correspondence_types ct
JOIN shipping_costs sc ON ct.correspondence_type_id = sc.correspondence_type_id
WHERE sc.sender_region = sc.recipient_region
  AND sc.declared_value = TRUE;

-- 4. Добавить в созданную таблицу виды корреспонденции, упаковывающиеся в коробки, максимальные размеры которых не указаны.
INSERT INTO selected_correspondence (
    correspondence_type_id,
    type_name,
    packaging,
    min_length,
    min_width,
    min_height,
    max_length,
    max_width,
    max_height,
    sender_region,
    recipient_region,
    cost
)
SELECT 
    ct.correspondence_type_id,
    ct.type_name,
    ct.packaging,
    ct.min_length,
    ct.min_width,
    ct.min_height,
    ct.max_length,
    ct.max_width,
    ct.max_height,
    NULL,
    NULL,
    NULL
FROM correspondence_types ct
WHERE LOWER(ct.packaging) LIKE '%коробк%'
  AND (ct.max_length IS NULL OR ct.max_width IS NULL OR ct.max_height IS NULL);

-- 5. В созданной таблице у всех видов корреспонденции, соответствующих размерам формата А5 или меньше (14.8 x 21.0 см), изменить название на «Письмо».
UPDATE selected_correspondence
SET type_name = 'Письмо'
WHERE (max_length <= 21.0 AND max_width <= 14.8)
   OR (max_length <= 14.8 AND max_width <= 21.0);

-- 6. Удалить из созданной таблицы все виды корреспонденции, которые можно отправить только внутри страны.
DELETE FROM selected_correspondence
WHERE sender_region = recipient_region;

-- 7. Посчитать средний вес и размеры для каждого наименования корреспонденции.
SELECT 
    type_name AS "Наименование корреспонденции",
    ROUND(AVG((min_weight + max_weight) / 2.0), 2) AS "Средний вес (г)",
    ROUND(AVG((min_length + max_length) / 2.0), 2) AS "Средняя длина (см)",
    ROUND(AVG((min_width + max_width) / 2.0), 2) AS "Средняя ширина (см)",
    ROUND(AVG((min_height + max_height) / 2.0), 2) AS "Средняя высота (см)"
FROM correspondence_types
GROUP BY type_name;
