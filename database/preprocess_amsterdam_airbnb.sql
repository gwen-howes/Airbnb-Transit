-- Builds the clean tables amsterdam.neighbourhoods and amsterdam.listings from the raw Inside Airbnb data.
-- Text columns become numbers and dates, personal columns are left out,
-- and all shapes are stored in metres (EPSG:28992, the Dutch national grid).
-- Run after the Inside Airbnb import described in docs/airbnb_data_preparation.md.

SET client_encoding TO 'UTF8';

CREATE SCHEMA IF NOT EXISTS amsterdam;

-- Neighbourhoods -----------------------------------------------------------

DROP TABLE IF EXISTS amsterdam.neighbourhoods;

CREATE TABLE amsterdam.neighbourhoods AS
SELECT
    neighbourhood,
    NULL::text AS district,   -- Inside Airbnb gives no districts for Amsterdam; kept so both cities have the same columns
    ST_Transform(geom, 28992)::geometry(MultiPolygon, 28992) AS geom,
    round((ST_Area(ST_Transform(geom, 28992)) / 1000000)::numeric, 2) AS area_km2
FROM airbnb_amsterdam.neighbourhoods
WHERE neighbourhood IS NOT NULL;

ALTER TABLE amsterdam.neighbourhoods ADD PRIMARY KEY (neighbourhood);
CREATE INDEX neighbourhoods_geom_idx ON amsterdam.neighbourhoods USING GIST (geom);
ANALYZE amsterdam.neighbourhoods;

-- Listings -----------------------------------------------------------------

DROP TABLE IF EXISTS amsterdam.listings;

CREATE TABLE amsterdam.listings AS
WITH
    -- The Amsterdam municipal boundary (OSM relation 47811, see docs/amsterdam_data_preparation.md).
    city AS (
        SELECT geom
        FROM osm_amsterdam.multipolygons
        WHERE osm_id = '47811'
    )
SELECT
    l.id::bigint                                                AS id,
    NULLIF(l.name, '')                                          AS name,
    l.listing_url,
    l.neighbourhood_cleansed                                    AS neighbourhood,
    l.property_type,
    l.room_type,
    NULLIF(l.accommodates, '')::integer                         AS accommodates,
    NULLIF(l.bedrooms, '')::integer                             AS bedrooms,
    NULLIF(l.beds, '')::integer                                 AS beds,
    -- "$1,234.00" becomes 1234.00. Inside Airbnb writes "$", but the currency is euro.
    replace(replace(NULLIF(l.price, ''), '$', ''), ',', '')::numeric(10, 2) AS price_eur,
    NULLIF(l.minimum_nights, '')::integer                       AS minimum_nights,
    NULLIF(l.availability_365, '')::integer                     AS availability_365,
    NULLIF(l.number_of_reviews, '')::integer                    AS number_of_reviews,
    NULLIF(l.number_of_reviews_ltm, '')::integer                AS reviews_last_12_months,
    NULLIF(l.review_scores_rating, '')::numeric(3, 2)           AS review_score,
    NULLIF(l.last_review, '')::date                             AS last_review,
    NULLIF(l.estimated_occupancy_l365d, '')::integer            AS estimated_occupancy_days,
    NULLIF(l.calculated_host_listings_count, '')::integer       AS host_listings_count,
    -- Convert from GPS degrees (EPSG:4326) to metres (EPSG:28992).
    ST_Transform(l.geom, 28992)::geometry(Point, 28992)         AS geom
FROM airbnb_amsterdam.listings AS l
CROSS JOIN city AS c
WHERE ST_Within(l.geom, c.geom);   -- keep only listings inside Amsterdam

-- Inside Airbnb gives every listing a unique id.
ALTER TABLE amsterdam.listings ADD PRIMARY KEY (id);
CREATE INDEX listings_geom_idx ON amsterdam.listings USING GIST (geom);
ANALYZE amsterdam.listings;

-- Check: number of neighbourhoods and listings, and how many listings have a price.
SELECT (SELECT count(*) FROM amsterdam.neighbourhoods) AS neighbourhoods,
       count(*) AS listings,
       count(price_eur) AS listings_with_price
FROM amsterdam.listings;
