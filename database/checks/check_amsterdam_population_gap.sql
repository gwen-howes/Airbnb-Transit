-- Lists the Amsterdam buurten whose population lies partly or fully outside
-- the 22 Inside Airbnb neighbourhoods, with the number of people outside.
-- Run after database/preprocess_amsterdam_population.sql.

SET client_encoding TO 'UTF8';

WITH
    -- All 22 neighbourhoods merged into one shape.
    covered AS (
        SELECT ST_Union(geom) AS geom
        FROM amsterdam.neighbourhoods
    ),
    -- For each buurt, the share of its area that lies outside that shape.
    outside AS (
        SELECT b.buurtcode,
               b.buurt_name,
               b.population,
               1 - ST_Area(ST_Intersection(b.geom, c.geom)) / ST_Area(b.geom) AS share_outside
        FROM amsterdam.buurten AS b
        CROSS JOIN covered AS c
    )
SELECT buurtcode,
       buurt_name,
       population,
       round(share_outside::numeric, 2)            AS share_outside,
       round((population * share_outside)::numeric) AS people_outside
FROM outside
WHERE population * share_outside >= 50
ORDER BY people_outside DESC;
