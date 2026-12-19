-- Builds the clean tables berlin.neighbourhoods and berlin.listings from the raw Inside Airbnb data.
-- Text columns become numbers and dates, personal columns are left out,
-- and all shapes are stored in metres (EPSG:25833).
-- Run after the Inside Airbnb import described in docs/airbnb_data_preparation.md.

SET client_encoding TO 'UTF8';

CREATE SCHEMA IF NOT EXISTS berlin;

-- Neighbourhoods -----------------------------------------------------------

DROP TABLE IF EXISTS berlin.neighbourhoods;

CREATE TABLE berlin.neighbourhoods AS
SELECT
    neighbourhood,
    neighbourhood_group AS district,                                    -- one of Berlin's 12 districts
    ST_Transform(geom, 25833)::geometry(MultiPolygon, 25833) AS geom,
    round((ST_Area(ST_Transform(geom, 25833)) / 1000000)::numeric, 2) AS area_km2
FROM airbnb_berlin.neighbourhoods
WHERE neighbourhood IS NOT NULL;   -- drops two small shapes that have no name

ALTER TABLE berlin.neighbourhoods ADD PRIMARY KEY (neighbourhood);
CREATE INDEX neighbourhoods_geom_idx ON berlin.neighbourhoods USING GIST (geom);
ANALYZE berlin.neighbourhoods;

-- Listings -----------------------------------------------------------------

DROP TABLE IF EXISTS berlin.listings;

CREATE TABLE berlin.listings AS
WITH
    -- The Berlin city boundary (OSM relation 62422, see docs/berlin_data_preparation.md).
    city AS (
        SELECT geom
        FROM osm_berlin.multipolygons
        WHERE osm_id = '62422'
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
    -- Convert from GPS degrees (EPSG:4326) to metres (EPSG:25833).
    ST_Transform(l.geom, 25833)::geometry(Point, 25833)         AS geom
FROM airbnb_berlin.listings AS l
CROSS JOIN city AS c
WHERE ST_Within(l.geom, c.geom);   -- keep only listings inside Berlin

-- Inside Airbnb gives every listing a unique id.
ALTER TABLE berlin.listings ADD PRIMARY KEY (id);
CREATE INDEX listings_geom_idx ON berlin.listings USING GIST (geom);
ANALYZE berlin.listings;

-- Check: number of neighbourhoods and listings, and how many listings have a price.
SELECT (SELECT count(*) FROM berlin.neighbourhoods) AS neighbourhoods,
       count(*) AS listings,
       count(price_eur) AS listings_with_price
FROM berlin.listings;
