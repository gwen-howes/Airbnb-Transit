-- Checks how the clean Inside Airbnb listings fit the neighbourhood shapes:
-- listings outside every shape, listings whose neighbourhood name differs from the shape
-- they lie in, and how much of the city area the shapes cover.
-- Run after database/preprocess_berlin_airbnb.sql and database/preprocess_amsterdam_airbnb.sql.

SET client_encoding TO 'UTF8';

-- For each listing, find the neighbourhood shape it lies in (at most one, even on a border).
SELECT 'berlin' AS city,
       count(*) AS listings,
       count(*) FILTER (WHERE s.neighbourhood IS NULL) AS outside_all_shapes,
       count(*) FILTER (WHERE s.neighbourhood <> l.neighbourhood) AS name_differs_from_shape
FROM berlin.listings AS l
LEFT JOIN LATERAL (
    SELECT n.neighbourhood
    FROM berlin.neighbourhoods AS n
    WHERE ST_Intersects(l.geom, n.geom)
    LIMIT 1
) AS s ON true
UNION ALL
SELECT 'amsterdam',
       count(*),
       count(*) FILTER (WHERE s.neighbourhood IS NULL),
       count(*) FILTER (WHERE s.neighbourhood <> l.neighbourhood)
FROM amsterdam.listings AS l
LEFT JOIN LATERAL (
    SELECT n.neighbourhood
    FROM amsterdam.neighbourhoods AS n
    WHERE ST_Intersects(l.geom, n.geom)
    LIMIT 1
) AS s ON true;

-- Area of all neighbourhood shapes compared with the area of the city boundary, in km².
SELECT 'berlin' AS city,
       (SELECT sum(area_km2) FROM berlin.neighbourhoods) AS neighbourhoods_km2,
       round((ST_Area(ST_Transform(geom, 25833)) / 1000000)::numeric, 2) AS city_km2
FROM osm_berlin.multipolygons
WHERE osm_id = '62422'
UNION ALL
SELECT 'amsterdam',
       (SELECT sum(area_km2) FROM amsterdam.neighbourhoods),
       round((ST_Area(ST_Transform(geom, 28992)) / 1000000)::numeric, 2)
FROM osm_amsterdam.multipolygons
WHERE osm_id = '47811';
