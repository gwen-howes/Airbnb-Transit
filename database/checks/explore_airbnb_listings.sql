-- Explores the raw Inside Airbnb listings of Berlin and Amsterdam: missing values,
-- prices, room types and how many licence entries contain contact details.
-- Run after the Inside Airbnb import described in docs/airbnb_data_preparation.md.

SET client_encoding TO 'UTF8';

-- A temporary view puts the columns we need from both cities into one list.
-- It disappears when this session ends. Empty text is treated as missing (NULL).
CREATE TEMP VIEW raw_listings AS
SELECT 'berlin' AS city,
       NULLIF(price, '') AS price,
       availability_365,
       room_type,
       NULLIF(license, '') AS license,
       NULLIF(neighbourhood_group_cleansed, '') AS district,
       price_quote_raw
FROM airbnb_berlin.listings
UNION ALL
SELECT 'amsterdam',
       NULLIF(price, ''),
       availability_365,
       room_type,
       NULLIF(license, ''),
       NULLIF(neighbourhood_group_cleansed, ''),
       price_quote_raw
FROM airbnb_amsterdam.listings;

-- Missing values and the currency.
SELECT city,
       count(*) AS listings,
       count(*) FILTER (WHERE price IS NULL) AS without_price,
       count(*) FILTER (WHERE price IS NULL AND availability_365 = '0') AS without_price_not_bookable,
       count(*) FILTER (WHERE license IS NULL) AS without_license,
       count(*) FILTER (WHERE license LIKE '%<br/>%') AS license_with_contact_text,
       count(*) FILTER (WHERE district IS NULL) AS without_district,
       count(*) FILTER (WHERE price_quote_raw LIKE '%"currency": "EUR"%') AS price_quotes_in_eur
FROM raw_listings
GROUP BY city;

-- Price per night in euros, for listings that have a price.
-- The text "$1,234.00" becomes the number 1234.00.
SELECT city,
       min(p) AS min_price,
       percentile_cont(0.5) WITHIN GROUP (ORDER BY p) AS median_price,
       max(p) AS max_price,
       count(*) FILTER (WHERE p > 1000) AS above_1000
FROM (
    SELECT city, replace(replace(price, '$', ''), ',', '')::numeric AS p
    FROM raw_listings
    WHERE price IS NOT NULL
) AS priced
GROUP BY city;

-- Listings per room type.
SELECT city, room_type, count(*) AS listings
FROM raw_listings
GROUP BY city, room_type
ORDER BY city, listings DESC;
