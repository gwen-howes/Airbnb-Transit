-- Checks how the clean Inside Airbnb listings fit the neighbourhood shapes:
-- listings outside every shape, listings outside the shape of their own neighbourhood,
-- and how much of the city area the shapes cover.
-- Run after database/preprocess_berlin_airbnb.sql and database/preprocess_amsterdam_airbnb.sql.

SET client_encoding TO 'UTF8';

-- Listings that lie in no neighbourhood shape.
SELECT 'berlin' AS city, count(*) AS outside_all_shapes
FROM berlin.listings
WHERE id NOT IN (SELECT l.id
                 FROM berlin.listings AS l, berlin.neighbourhoods AS n
                 WHERE ST_Intersects(l.geom, n.geom))
UNION
SELECT 'amsterdam', count(*)
FROM amsterdam.listings
WHERE id NOT IN (SELECT l.id
                 FROM amsterdam.listings AS l, amsterdam.neighbourhoods AS n
                 WHERE ST_Intersects(l.geom, n.geom));

-- Listings that do not lie in the shape of the neighbourhood Inside Airbnb names for them.
SELECT 'berlin' AS city, count(*) AS outside_own_neighbourhood
FROM berlin.listings
WHERE id NOT IN (SELECT l.id
                 FROM berlin.listings AS l, berlin.neighbourhoods AS n
                 WHERE n.neighbourhood = l.neighbourhood
                   AND ST_Intersects(l.geom, n.geom))
UNION
SELECT 'amsterdam', count(*)
FROM amsterdam.listings
WHERE id NOT IN (SELECT l.id
                 FROM amsterdam.listings AS l, amsterdam.neighbourhoods AS n
                 WHERE n.neighbourhood = l.neighbourhood
                   AND ST_Intersects(l.geom, n.geom));

-- Area of all neighbourhood shapes compared with the area of the city boundary, in km².
SELECT 'berlin' AS city,
       (SELECT sum(area_km2) FROM berlin.neighbourhoods) AS neighbourhoods_km2,
       ST_Area(ST_Transform(geom, 25833)) / 1000000 AS city_km2
FROM osm_berlin.multipolygons
WHERE osm_id = '62422'
UNION
SELECT 'amsterdam',
       (SELECT sum(area_km2) FROM amsterdam.neighbourhoods),
       ST_Area(ST_Transform(geom, 28992)) / 1000000
FROM osm_amsterdam.multipolygons
WHERE osm_id = '47811';
