-- Builds the schema api: the views that the backend reads. Each view combines Berlin and Amsterdam
-- with a city column, and gives all geometry in EPSG:4326 (longitude and latitude), which web maps expect.
-- The backend filters these views with ordinary WHERE conditions, for example on city, room type or price.
-- Run after database/preprocess_city_boundaries.sql, database/analyse_price_by_distance.sql
-- and database/analyse_neighbourhood_stats.sql.

SET client_encoding TO 'UTF8';

CREATE SCHEMA IF NOT EXISTS api;

DROP VIEW IF EXISTS api.listings;
DROP VIEW IF EXISTS api.stops;
DROP VIEW IF EXISTS api.neighbourhoods;
DROP VIEW IF EXISTS api.city_boundaries;
DROP VIEW IF EXISTS api.price_by_distance_band;
DROP VIEW IF EXISTS api.price_by_rail_distance_band;
DROP VIEW IF EXISTS api.distance_bands;
DROP VIEW IF EXISTS api.rail_distance_bands;

-- Listings with their transit measures ---------------------------------

CREATE VIEW api.listings AS
SELECT 'berlin' AS city, l.id, l.name, l.listing_url, l.neighbourhood, l.property_type, l.room_type,
       l.accommodates, l.bedrooms, l.beds, l.price_eur, l.minimum_nights, l.availability_365,
       l.number_of_reviews, l.reviews_last_12_months, l.review_score, l.last_review,
       l.estimated_occupancy_days, l.host_listings_count,
       t.nearest_stop_m, t.nearest_rail_m, t.stops_within_400m, t.stops_within_800m,
       ST_Transform(l.geom, 4326) AS geom
FROM berlin.listings AS l, berlin.listing_transit AS t
WHERE t.id = l.id
UNION
SELECT 'amsterdam', l.id, l.name, l.listing_url, l.neighbourhood, l.property_type, l.room_type,
       l.accommodates, l.bedrooms, l.beds, l.price_eur, l.minimum_nights, l.availability_365,
       l.number_of_reviews, l.reviews_last_12_months, l.review_score, l.last_review,
       l.estimated_occupancy_days, l.host_listings_count,
       t.nearest_stop_m, t.nearest_rail_m, t.stops_within_400m, t.stops_within_800m,
       ST_Transform(l.geom, 4326)
FROM amsterdam.listings AS l, amsterdam.listing_transit AS t
WHERE t.id = l.id;

-- Stops ----------------------------------------------------------------

CREATE VIEW api.stops AS
SELECT 'berlin' AS city, osm_id, name, mode, ST_Transform(geom, 4326) AS geom
FROM berlin.transit_stops
UNION
SELECT 'amsterdam', osm_id, name, mode, ST_Transform(geom, 4326)
FROM amsterdam.transit_stops;

-- Neighbourhoods with their statistics ---------------------------------

CREATE VIEW api.neighbourhoods AS
SELECT s.*, ST_Transform(n.geom, 4326) AS geom
FROM analysis.neighbourhood_stats AS s, berlin.neighbourhoods AS n
WHERE s.city = 'berlin' AND s.neighbourhood = n.neighbourhood
UNION
SELECT s.*, ST_Transform(n.geom, 4326)
FROM analysis.neighbourhood_stats AS s, amsterdam.neighbourhoods AS n
WHERE s.city = 'amsterdam' AND s.neighbourhood = n.neighbourhood;

-- City boundaries ------------------------------------------------------

-- City boundaries ------------------------------------------------------

CREATE VIEW api.city_boundaries AS
SELECT 'berlin' AS city, name, area_km2, ST_Transform(geom, 4326) AS geom
FROM berlin.city_boundary
UNION
SELECT 'amsterdam', name, area_km2, ST_Transform(geom, 4326)
FROM amsterdam.city_boundary;

-- Price tables and distance bands --------------------------------------

CREATE VIEW api.price_by_distance_band AS
SELECT * FROM analysis.price_by_distance_band;

CREATE VIEW api.price_by_rail_distance_band AS
SELECT * FROM analysis.price_by_rail_distance_band;

CREATE VIEW api.distance_bands AS
SELECT * FROM analysis.distance_bands;

CREATE VIEW api.rail_distance_bands AS
SELECT * FROM analysis.rail_distance_bands;

-- Checks ---------------------------------------------------------------

-- Number of rows per view and city.
SELECT 'listings' AS view_name, city, count(*) AS rows FROM api.listings GROUP BY city
UNION
SELECT 'stops', city, count(*) FROM api.stops GROUP BY city
UNION
SELECT 'neighbourhoods', city, count(*) FROM api.neighbourhoods GROUP BY city
UNION
SELECT 'city_boundaries', city, count(*) FROM api.city_boundaries GROUP BY city
ORDER BY view_name, city;

-- The coordinate system of each geometry, which should be 4326 everywhere.
SELECT 'listings' AS view_name, ST_SRID(geom) AS srid, count(*) AS rows FROM api.listings GROUP BY ST_SRID(geom)
UNION
SELECT 'stops', ST_SRID(geom), count(*) FROM api.stops GROUP BY ST_SRID(geom)
UNION
SELECT 'neighbourhoods', ST_SRID(geom), count(*) FROM api.neighbourhoods GROUP BY ST_SRID(geom)
UNION
SELECT 'city_boundaries', ST_SRID(geom), count(*) FROM api.city_boundaries GROUP BY ST_SRID(geom);

-- One sample listing per city, the one with the smallest id, without its geometry.
SELECT city, id, name, room_type, price_eur, nearest_stop_m, nearest_rail_m, stops_within_400m
FROM api.listings
WHERE id IN (SELECT min(id) FROM api.listings GROUP BY city);
