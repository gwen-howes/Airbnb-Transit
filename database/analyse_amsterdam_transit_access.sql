-- Builds amsterdam.listing_transit: for every Amsterdam listing, the distance to the nearest stop
-- and to the nearest rail stop, and the number of stops within 400 m and 800 m.
-- All distances are in metres, because listings and stops are stored in EPSG:28992.
-- Run after database/preprocess_amsterdam_stops.sql and database/preprocess_amsterdam_airbnb.sql.

SET client_encoding TO 'UTF8';

DROP TABLE IF EXISTS amsterdam.listing_transit;

CREATE TABLE amsterdam.listing_transit (
    id                bigint PRIMARY KEY,   -- the listing id from amsterdam.listings
    nearest_stop_m    double precision,     -- distance to the nearest stop of any mode
    nearest_rail_m    double precision,     -- distance to the nearest subway, light_rail or train stop
    stops_within_400m integer,              -- number of differently named stops within 400 m
    stops_within_800m integer               -- number of differently named stops within 800 m
);

-- One row per listing.
INSERT INTO amsterdam.listing_transit (id)
SELECT id FROM amsterdam.listings;

-- Distance to the nearest stop. Only stops within 2,000 m are searched;
-- a listing with no stop that close keeps an empty value.
UPDATE amsterdam.listing_transit
SET nearest_stop_m =
    (SELECT min(ST_Distance(l.geom, s.geom))
     FROM amsterdam.listings AS l, amsterdam.transit_stops AS s
     WHERE l.id = amsterdam.listing_transit.id
       AND ST_DWithin(l.geom, s.geom, 2000));

-- Distance to the nearest rail stop (metro or train).
UPDATE amsterdam.listing_transit
SET nearest_rail_m =
    (SELECT min(ST_Distance(l.geom, s.geom))
     FROM amsterdam.listings AS l, amsterdam.transit_stops AS s
     WHERE l.id = amsterdam.listing_transit.id
       AND s.mode IN ('subway', 'light_rail', 'train')
       AND ST_DWithin(l.geom, s.geom, 2000));

-- Number of stops within 400 m. Points with the same name count as one stop.
UPDATE amsterdam.listing_transit
SET stops_within_400m =
    (SELECT count(DISTINCT s.name)
     FROM amsterdam.listings AS l, amsterdam.transit_stops AS s
     WHERE l.id = amsterdam.listing_transit.id
       AND ST_DWithin(l.geom, s.geom, 400));

-- Number of stops within 800 m.
UPDATE amsterdam.listing_transit
SET stops_within_800m =
    (SELECT count(DISTINCT s.name)
     FROM amsterdam.listings AS l, amsterdam.transit_stops AS s
     WHERE l.id = amsterdam.listing_transit.id
       AND ST_DWithin(l.geom, s.geom, 800));

ANALYZE amsterdam.listing_transit;

-- Check: number of listings, how many have no stop or no rail stop within 2,000 m,
-- and the average of each measure.
SELECT count(*) AS listings,
       count(nearest_stop_m) AS with_stop_within_2000m,
       count(nearest_rail_m) AS with_rail_within_2000m,
       avg(nearest_stop_m) AS avg_nearest_stop_m,
       avg(nearest_rail_m) AS avg_nearest_rail_m,
       avg(stops_within_400m) AS avg_stops_400m,
       avg(stops_within_800m) AS avg_stops_800m
FROM amsterdam.listing_transit;

-- Check: how many stops have no name and are therefore not counted.
SELECT count(*) AS stops_without_name
FROM amsterdam.transit_stops
WHERE name IS NULL;
