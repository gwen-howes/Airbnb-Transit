-- Builds the clean tables amsterdam.neighbourhoods and amsterdam.listings from the raw Inside Airbnb data.
-- Personal columns are left out, and all shapes are stored in metres (EPSG:28992, the Dutch national grid).
-- Run after the Inside Airbnb import described in docs/airbnb_data_preparation.md.

SET client_encoding TO 'UTF8';

CREATE SCHEMA IF NOT EXISTS amsterdam;

DROP TABLE IF EXISTS amsterdam.listings;
DROP TABLE IF EXISTS amsterdam.neighbourhoods;

-- Neighbourhoods -----------------------------------------------------------

CREATE TABLE amsterdam.neighbourhoods (
    neighbourhood varchar PRIMARY KEY,
    district      varchar,                        -- empty: Inside Airbnb gives no districts for Amsterdam
    area_km2      double precision,
    geom          geometry(MultiPolygon, 28992)
);

INSERT INTO amsterdam.neighbourhoods (neighbourhood, district, area_km2, geom)
SELECT neighbourhood,
       neighbourhood_group,
       ST_Area(ST_Transform(geom, 28992)) / 1000000,   -- area in metres², divided to get km²
       ST_Transform(geom, 28992)
FROM airbnb_amsterdam.neighbourhoods
WHERE neighbourhood IS NOT NULL;

CREATE INDEX neighbourhoods_geom_idx ON amsterdam.neighbourhoods USING GIST (geom);
ANALYZE amsterdam.neighbourhoods;

-- Listings -----------------------------------------------------------------

CREATE TABLE amsterdam.listings (
    id                       bigint PRIMARY KEY,   -- Inside Airbnb gives every listing a unique id
    name                     varchar,
    listing_url              varchar,
    neighbourhood            varchar,
    property_type            varchar,
    room_type                varchar,
    accommodates             integer,
    bedrooms                 integer,
    beds                     integer,
    price_eur                numeric(10, 2),
    minimum_nights           integer,
    availability_365         integer,
    number_of_reviews        integer,
    reviews_last_12_months   integer,
    review_score             double precision,
    last_review              date,
    estimated_occupancy_days integer,
    host_listings_count      integer,
    geom                     geometry(Point, 28992)
);

-- Copy every listing that lies inside Amsterdam.
-- The boundary is OSM relation 47811 (see docs/amsterdam_data_preparation.md).
INSERT INTO amsterdam.listings
SELECT l.id, l.name, l.listing_url, l.neighbourhood_cleansed, l.property_type, l.room_type,
       l.accommodates, l.bedrooms, l.beds,
       -- The price is text such as "$1,234.00": "$" and "," are removed and the rest
       -- becomes a number. Inside Airbnb writes "$", but the currency is euro.
       CAST(replace(replace(l.price, '$', ''), ',', '') AS numeric),
       l.minimum_nights, l.availability_365, l.number_of_reviews, l.number_of_reviews_ltm,
       l.review_scores_rating, l.last_review, l.estimated_occupancy_l365d,
       l.calculated_host_listings_count,
       ST_Transform(l.geom, 28992)                  -- from GPS degrees (EPSG:4326) to metres
FROM airbnb_amsterdam.listings AS l, osm_amsterdam.multipolygons AS c
WHERE c.osm_id = '47811'
  AND ST_Within(l.geom, c.geom);                    -- keep only listings inside Amsterdam

CREATE INDEX listings_geom_idx ON amsterdam.listings USING GIST (geom);
ANALYZE amsterdam.listings;

-- Check: number of neighbourhoods and listings, and how many listings have a price.
SELECT count(*) AS neighbourhoods FROM amsterdam.neighbourhoods;
SELECT count(*) AS listings, count(price_eur) AS listings_with_price FROM amsterdam.listings;
