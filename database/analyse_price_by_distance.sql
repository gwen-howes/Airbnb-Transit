-- Builds two sets of distance bands and two views with the number of listings and the
-- average price per night for each city, band and room type, and for all room types together:
-- analysis.price_by_distance_band uses the distance to the nearest stop of any mode,
-- analysis.price_by_rail_distance_band uses the distance to the nearest rail stop.
-- Listings above 1,000 euros are left out, because a few extreme prices would pull the averages up.
-- Run after database/analyse_berlin_transit_access.sql and database/analyse_amsterdam_transit_access.sql.

SET client_encoding TO 'UTF8';

-- The schema "analysis" holds results that are shared by both cities.
CREATE SCHEMA IF NOT EXISTS analysis;

DROP VIEW IF EXISTS analysis.price_by_distance_band;
DROP VIEW IF EXISTS analysis.price_by_rail_distance_band;
DROP TABLE IF EXISTS analysis.distance_bands;
DROP TABLE IF EXISTS analysis.rail_distance_bands;

-- Distance bands -------------------------------------------------------

-- A listing belongs to a band if its distance is at least min_m and less than max_m.

-- Bands for the distance to the nearest stop of any mode. The last band has no real upper limit.
CREATE TABLE analysis.distance_bands (
    band       varchar PRIMARY KEY,
    sort_order integer,
    min_m      double precision,
    max_m      double precision
);

INSERT INTO analysis.distance_bands (band, sort_order, min_m, max_m) VALUES
    ('0-200 m',    1,   0,     200),
    ('200-400 m',  2, 200,     400),
    ('400-800 m',  3, 400,     800),
    ('over 800 m', 4, 800, 1000000);

-- Bands for the distance to the nearest rail stop. Rail stops are further apart, so the bands
-- are wider. The nearest rail stop was only searched within 2,000 m, so the last band ends there.
CREATE TABLE analysis.rail_distance_bands (
    band       varchar PRIMARY KEY,
    sort_order integer,
    min_m      double precision,
    max_m      double precision
);

INSERT INTO analysis.rail_distance_bands (band, sort_order, min_m, max_m) VALUES
    ('0-400 m',       1,    0,  400),
    ('400-800 m',     2,  400,  800),
    ('800-1,200 m',   3,  800, 1200),
    ('1,200-2,000 m', 4, 1200, 2001);   -- 2001, so that a distance of exactly 2,000 m is included

-- Price by distance to the nearest stop -------------------------------

CREATE VIEW analysis.price_by_distance_band AS
-- Berlin, per room type.
SELECT 'berlin' AS city, b.band, b.sort_order, l.room_type,
       count(*) AS listings, count(l.price_eur) AS listings_with_price, avg(l.price_eur) AS avg_price_eur
FROM berlin.listings AS l, berlin.listing_transit AS t, analysis.distance_bands AS b
WHERE t.id = l.id
  AND t.nearest_stop_m >= b.min_m AND t.nearest_stop_m < b.max_m
  AND (l.price_eur IS NULL OR l.price_eur <= 1000)
GROUP BY b.band, b.sort_order, l.room_type
UNION
-- Berlin, all room types together.
SELECT 'berlin', b.band, b.sort_order, 'All',
       count(*), count(l.price_eur), avg(l.price_eur)
FROM berlin.listings AS l, berlin.listing_transit AS t, analysis.distance_bands AS b
WHERE t.id = l.id
  AND t.nearest_stop_m >= b.min_m AND t.nearest_stop_m < b.max_m
  AND (l.price_eur IS NULL OR l.price_eur <= 1000)
GROUP BY b.band, b.sort_order
UNION
-- Amsterdam, per room type.
SELECT 'amsterdam', b.band, b.sort_order, l.room_type,
       count(*), count(l.price_eur), avg(l.price_eur)
FROM amsterdam.listings AS l, amsterdam.listing_transit AS t, analysis.distance_bands AS b
WHERE t.id = l.id
  AND t.nearest_stop_m >= b.min_m AND t.nearest_stop_m < b.max_m
  AND (l.price_eur IS NULL OR l.price_eur <= 1000)
GROUP BY b.band, b.sort_order, l.room_type
UNION
-- Amsterdam, all room types together.
SELECT 'amsterdam', b.band, b.sort_order, 'All',
       count(*), count(l.price_eur), avg(l.price_eur)
FROM amsterdam.listings AS l, amsterdam.listing_transit AS t, analysis.distance_bands AS b
WHERE t.id = l.id
  AND t.nearest_stop_m >= b.min_m AND t.nearest_stop_m < b.max_m
  AND (l.price_eur IS NULL OR l.price_eur <= 1000)
GROUP BY b.band, b.sort_order;

-- Price by distance to the nearest rail stop --------------------------

CREATE VIEW analysis.price_by_rail_distance_band AS
-- Berlin, per room type.
SELECT 'berlin' AS city, b.band, b.sort_order, l.room_type,
       count(*) AS listings, count(l.price_eur) AS listings_with_price, avg(l.price_eur) AS avg_price_eur
FROM berlin.listings AS l, berlin.listing_transit AS t, analysis.rail_distance_bands AS b
WHERE t.id = l.id
  AND t.nearest_rail_m >= b.min_m AND t.nearest_rail_m < b.max_m
  AND (l.price_eur IS NULL OR l.price_eur <= 1000)
GROUP BY b.band, b.sort_order, l.room_type
UNION
-- Berlin, all room types together.
SELECT 'berlin', b.band, b.sort_order, 'All',
       count(*), count(l.price_eur), avg(l.price_eur)
FROM berlin.listings AS l, berlin.listing_transit AS t, analysis.rail_distance_bands AS b
WHERE t.id = l.id
  AND t.nearest_rail_m >= b.min_m AND t.nearest_rail_m < b.max_m
  AND (l.price_eur IS NULL OR l.price_eur <= 1000)
GROUP BY b.band, b.sort_order
UNION
-- Amsterdam, per room type.
SELECT 'amsterdam', b.band, b.sort_order, l.room_type,
       count(*), count(l.price_eur), avg(l.price_eur)
FROM amsterdam.listings AS l, amsterdam.listing_transit AS t, analysis.rail_distance_bands AS b
WHERE t.id = l.id
  AND t.nearest_rail_m >= b.min_m AND t.nearest_rail_m < b.max_m
  AND (l.price_eur IS NULL OR l.price_eur <= 1000)
GROUP BY b.band, b.sort_order, l.room_type
UNION
-- Amsterdam, all room types together.
SELECT 'amsterdam', b.band, b.sort_order, 'All',
       count(*), count(l.price_eur), avg(l.price_eur)
FROM amsterdam.listings AS l, amsterdam.listing_transit AS t, analysis.rail_distance_bands AS b
WHERE t.id = l.id
  AND t.nearest_rail_m >= b.min_m AND t.nearest_rail_m < b.max_m
  AND (l.price_eur IS NULL OR l.price_eur <= 1000)
GROUP BY b.band, b.sort_order;

-- Checks ---------------------------------------------------------------

-- All room types, by distance to the nearest stop.
SELECT city, band, listings, listings_with_price, avg_price_eur
FROM analysis.price_by_distance_band
WHERE room_type = 'All'
ORDER BY city, sort_order;

-- All room types, by distance to the nearest rail stop.
SELECT city, band, listings, listings_with_price, avg_price_eur
FROM analysis.price_by_rail_distance_band
WHERE room_type = 'All'
ORDER BY city, sort_order;

-- Entire homes only, by distance to the nearest rail stop. Entire homes are the largest
-- group in both cities, so their averages are the most reliable.
SELECT city, band, listings, listings_with_price, avg_price_eur
FROM analysis.price_by_rail_distance_band
WHERE room_type = 'Entire home/apt'
ORDER BY city, sort_order;
