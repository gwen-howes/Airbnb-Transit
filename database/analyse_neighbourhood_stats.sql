-- Builds the view analysis.neighbourhood_stats: for every neighbourhood in Berlin and Amsterdam,
-- its area and population, the number of listings and entire homes, the average price,
-- the average distance to a stop and to a rail stop, and the number of stops,
-- also per km² and per 1,000 residents.
-- Listings and stops are assigned to a neighbourhood by location (ST_Within).
-- Average prices leave out listings above 1,000 euros.
-- Run after database/analyse_berlin_transit_access.sql, database/analyse_amsterdam_transit_access.sql
-- and the two population scripts.

SET client_encoding TO 'UTF8';

CREATE SCHEMA IF NOT EXISTS analysis;

DROP VIEW IF EXISTS analysis.neighbourhood_stats;

CREATE VIEW analysis.neighbourhood_stats AS
SELECT s.*,
       s.listings / s.area_km2              AS listings_per_km2,
       1000 * s.listings / s.population     AS listings_per_1000_residents,
       s.stops / s.area_km2                 AS stops_per_km2
FROM (
    -- Berlin -------------------------------------------------------------
    SELECT 'berlin' AS city, n.neighbourhood, n.district, n.area_km2, p.population,
           (SELECT count(*) FROM berlin.listings AS l
            WHERE ST_Within(l.geom, n.geom))                                      AS listings,
           (SELECT count(*) FROM berlin.listings AS l
            WHERE ST_Within(l.geom, n.geom) AND l.room_type = 'Entire home/apt')  AS entire_homes,
           (SELECT avg(l.price_eur) FROM berlin.listings AS l
            WHERE ST_Within(l.geom, n.geom) AND l.price_eur <= 1000)              AS avg_price_eur,
           (SELECT avg(t.nearest_stop_m) FROM berlin.listings AS l, berlin.listing_transit AS t
            WHERE t.id = l.id AND ST_Within(l.geom, n.geom))                      AS avg_nearest_stop_m,
           (SELECT avg(t.nearest_rail_m) FROM berlin.listings AS l, berlin.listing_transit AS t
            WHERE t.id = l.id AND ST_Within(l.geom, n.geom))                      AS avg_nearest_rail_m,
           (SELECT count(*) FROM berlin.transit_stops AS st
            WHERE ST_Within(st.geom, n.geom))                                     AS stops
    FROM berlin.neighbourhoods AS n, berlin.neighbourhood_population AS p
    WHERE p.neighbourhood = n.neighbourhood
    UNION
    -- Amsterdam ----------------------------------------------------------
    SELECT 'amsterdam', n.neighbourhood, n.district, n.area_km2, p.population,
           (SELECT count(*) FROM amsterdam.listings AS l
            WHERE ST_Within(l.geom, n.geom)),
           (SELECT count(*) FROM amsterdam.listings AS l
            WHERE ST_Within(l.geom, n.geom) AND l.room_type = 'Entire home/apt'),
           (SELECT avg(l.price_eur) FROM amsterdam.listings AS l
            WHERE ST_Within(l.geom, n.geom) AND l.price_eur <= 1000),
           (SELECT avg(t.nearest_stop_m) FROM amsterdam.listings AS l, amsterdam.listing_transit AS t
            WHERE t.id = l.id AND ST_Within(l.geom, n.geom)),
           (SELECT avg(t.nearest_rail_m) FROM amsterdam.listings AS l, amsterdam.listing_transit AS t
            WHERE t.id = l.id AND ST_Within(l.geom, n.geom)),
           (SELECT count(*) FROM amsterdam.transit_stops AS st
            WHERE ST_Within(st.geom, n.geom))
    FROM amsterdam.neighbourhoods AS n, amsterdam.neighbourhood_population AS p
    WHERE p.neighbourhood = n.neighbourhood
) AS s;

-- Check: totals per city. The listings should add up to 12,376 and 10,612,
-- because every listing lies in exactly one neighbourhood.
SELECT city, count(*) AS neighbourhoods, sum(listings) AS listings, sum(entire_homes) AS entire_homes,
       sum(stops) AS stops, sum(population) AS population
FROM analysis.neighbourhood_stats
GROUP BY city;

-- Check: all neighbourhoods, those with the most listings per 1,000 residents first.
SELECT city, neighbourhood, listings, population, listings_per_1000_residents,
       listings_per_km2, avg_price_eur, avg_nearest_rail_m
FROM analysis.neighbourhood_stats
ORDER BY city, listings_per_1000_residents DESC;
