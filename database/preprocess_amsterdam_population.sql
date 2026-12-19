-- Builds amsterdam.buurten (the 519 CBS neighbourhoods of 2025 with their population)
-- and amsterdam.neighbourhood_population (population per Inside Airbnb neighbourhood).
-- A buurt that lies in several neighbourhoods is split by area.
-- Run after database/preprocess_amsterdam_airbnb.sql and the population import described in docs/airbnb_data_preparation.md.

SET client_encoding TO 'UTF8';

CREATE SCHEMA IF NOT EXISTS amsterdam;

DROP TABLE IF EXISTS amsterdam.neighbourhood_population;
DROP TABLE IF EXISTS amsterdam.buurten;

-- Buurten with population ----------------------------------------------

CREATE TABLE amsterdam.buurten AS
SELECT
    buurtcode,
    buurtnaam                                  AS buurt_name,
    -- CBS writes -99997 when a figure is not available, here for two large water areas.
    CASE WHEN aantal_inwoners < 0 THEN 0 ELSE aantal_inwoners END::integer AS population,
    geom::geometry(MultiPolygon, 28992)        AS geom
FROM stats_amsterdam.buurten;

ALTER TABLE amsterdam.buurten ADD PRIMARY KEY (buurtcode);
CREATE INDEX buurten_geom_idx ON amsterdam.buurten USING GIST (geom);
ANALYZE amsterdam.buurten;

-- Population per neighbourhood -----------------------------------------

-- Each buurt adds the share of its population that matches the share
-- of its area lying inside the neighbourhood.
CREATE TABLE amsterdam.neighbourhood_population AS
SELECT
    n.neighbourhood,
    round(sum(b.population * ST_Area(ST_Intersection(b.geom, n.geom)) / ST_Area(b.geom)))::integer AS population
FROM amsterdam.neighbourhoods AS n
JOIN amsterdam.buurten AS b ON ST_Intersects(b.geom, n.geom)
GROUP BY n.neighbourhood;

ALTER TABLE amsterdam.neighbourhood_population ADD PRIMARY KEY (neighbourhood);

-- Check: buurten and total population, and how much of it reached the neighbourhoods.
-- The difference is mainly Weesp, which no Inside Airbnb neighbourhood covers.
SELECT (SELECT count(*) FROM amsterdam.buurten)                      AS buurten,
       (SELECT sum(population) FROM amsterdam.buurten)               AS population_total,
       (SELECT count(*) FROM amsterdam.neighbourhood_population)     AS neighbourhoods_with_population,
       (SELECT sum(population) FROM amsterdam.neighbourhood_population) AS population_in_neighbourhoods,
       (SELECT min(population) FROM amsterdam.neighbourhood_population) AS smallest_neighbourhood;
