-- Builds the clean tables berlin.neighbourhoods and berlin.listings from the raw Inside Airbnb data.
-- Personal columns are left out, and all shapes are stored in metres (EPSG:25833).
-- Run after the Inside Airbnb import described in docs/airbnb_data_preparation.md.

SET client_encoding TO 'UTF8';

CREATE SCHEMA IF NOT EXISTS berlin;

DROP TABLE IF EXISTS berlin.listings;
DROP TABLE IF EXISTS berlin.neighbourhoods;

-- Neighbourhoods -----------------------------------------------------------

CREATE TABLE berlin.neighbourhoods (
    neighbourhood varchar PRIMARY KEY,
    district      varchar,                        -- one of Berlin's 12 districts
    area_km2      double precision,
    geom          geometry(MultiPolygon, 25833)
);

INSERT INTO berlin.neighbourhoods (neighbourhood, district, area_km2, geom)
SELECT neighbourhood,
       neighbourhood_group,
       ST_Area(ST_Transform(geom, 25833)) / 1000000,   -- area in metres², divided to get km²
       ST_Transform(geom, 25833)
FROM airbnb_berlin.neighbourhoods
WHERE neighbourhood IS NOT NULL;   -- drops two small shapes that have no name

CREATE INDEX neighbourhoods_geom_idx ON berlin.neighbourhoods USING GIST (geom);
ANALYZE berlin.neighbourhoods;

-- Listings -----------------------------------------------------------------

CREATE TABLE berlin.listings (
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
    geom                     geometry(Point, 25833)
);

-- Copy every listing that lies inside Berlin.
-- The boundary is OSM relation 62422 (see docs/berlin_data_preparation.md).
INSERT INTO berlin.listings
SELECT l.id, l.name, l.listing_url, l.neighbourhood_cleansed, l.property_type, l.room_type,
       l.accommodates, l.bedrooms, l.beds,
       -- The price is text such as "$1,234.00": "$" and "," are removed and the rest
       -- becomes a number. Inside Airbnb writes "$", but the currency is euro.
       CAST(replace(replace(l.price, '$', ''), ',', '') AS numeric),
       l.minimum_nights, l.availability_365, l.number_of_reviews, l.number_of_reviews_ltm,
       l.review_scores_rating, l.last_review, l.estimated_occupancy_l365d,
       l.calculated_host_listings_count,
       ST_Transform(l.geom, 25833)                  -- from GPS degrees (EPSG:4326) to metres
FROM airbnb_berlin.listings AS l, osm_berlin.multipolygons AS c
WHERE c.osm_id = '62422'
  AND ST_Within(l.geom, c.geom);                    -- keep only listings inside Berlin

CREATE INDEX listings_geom_idx ON berlin.listings USING GIST (geom);
ANALYZE berlin.listings;

-- Check: number of neighbourhoods and listings, and how many listings have a price.
SELECT count(*) AS neighbourhoods FROM berlin.neighbourhoods;
SELECT count(*) AS listings, count(price_eur) AS listings_with_price FROM berlin.listings;
