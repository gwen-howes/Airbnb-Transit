-- Explores the raw Inside Airbnb listings of Berlin and Amsterdam: missing prices,
-- price statistics, the currency of the prices and the room types.
-- Run after the Inside Airbnb import described in docs/airbnb_data_preparation.md.

SET client_encoding TO 'UTF8';

-- Listings without a price.
SELECT 'berlin' AS city, count(*) AS without_price
FROM airbnb_berlin.listings WHERE price IS NULL
UNION
SELECT 'amsterdam', count(*)
FROM airbnb_amsterdam.listings WHERE price IS NULL;

-- Listings without a price that cannot be booked in the next 365 days.
SELECT 'berlin' AS city, count(*) AS without_price_not_bookable
FROM airbnb_berlin.listings WHERE price IS NULL AND availability_365 = 0
UNION
SELECT 'amsterdam', count(*)
FROM airbnb_amsterdam.listings WHERE price IS NULL AND availability_365 = 0;

-- Listings without a district (Inside Airbnb gives districts only for Berlin).
SELECT 'berlin' AS city, count(*) AS without_district
FROM airbnb_berlin.listings WHERE neighbourhood_group_cleansed IS NULL
UNION
SELECT 'amsterdam', count(*)
FROM airbnb_amsterdam.listings WHERE neighbourhood_group_cleansed IS NULL;

-- Price per night in euros. The price is stored as text such as "$1,234.00",
-- so "$" and "," are removed and the rest is converted to a number.
SELECT 'berlin' AS city, min(p) AS min_price, avg(p) AS avg_price, max(p) AS max_price
FROM (SELECT CAST(replace(replace(price, '$', ''), ',', '') AS numeric) AS p
      FROM airbnb_berlin.listings WHERE price IS NOT NULL) AS b
UNION
SELECT 'amsterdam', min(p), avg(p), max(p)
FROM (SELECT CAST(replace(replace(price, '$', ''), ',', '') AS numeric) AS p
      FROM airbnb_amsterdam.listings WHERE price IS NOT NULL) AS a;

-- The same average without the listings above 1,000 euros, and how many those are.
SELECT 'berlin' AS city, avg(p) AS avg_price_up_to_1000,
       (SELECT count(*) FROM airbnb_berlin.listings
        WHERE price IS NOT NULL AND CAST(replace(replace(price, '$', ''), ',', '') AS numeric) > 1000) AS above_1000
FROM (SELECT CAST(replace(replace(price, '$', ''), ',', '') AS numeric) AS p
      FROM airbnb_berlin.listings WHERE price IS NOT NULL) AS b
WHERE p <= 1000
UNION
SELECT 'amsterdam', avg(p),
       (SELECT count(*) FROM airbnb_amsterdam.listings
        WHERE price IS NOT NULL AND CAST(replace(replace(price, '$', ''), ',', '') AS numeric) > 1000)
FROM (SELECT CAST(replace(replace(price, '$', ''), ',', '') AS numeric) AS p
      FROM airbnb_amsterdam.listings WHERE price IS NOT NULL) AS a
WHERE p <= 1000;

-- The currency: the raw price quote of the listing with the smallest id that has one.
SELECT 'berlin' AS city, id, price, price_quote_raw
FROM airbnb_berlin.listings
WHERE id = (SELECT min(id) FROM airbnb_berlin.listings WHERE price_quote_raw IS NOT NULL)
UNION
SELECT 'amsterdam', id, price, price_quote_raw
FROM airbnb_amsterdam.listings
WHERE id = (SELECT min(id) FROM airbnb_amsterdam.listings WHERE price_quote_raw IS NOT NULL);

-- Listings per room type.
SELECT 'berlin' AS city, room_type, count(*) AS listings
FROM airbnb_berlin.listings GROUP BY room_type
UNION
SELECT 'amsterdam', room_type, count(*)
FROM airbnb_amsterdam.listings GROUP BY room_type
ORDER BY city, listings DESC;
