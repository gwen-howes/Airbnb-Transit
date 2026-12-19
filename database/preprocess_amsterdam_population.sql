-- Builds amsterdam.buurten (the 519 CBS neighbourhoods of 2025 with their population)
-- and amsterdam.neighbourhood_population (population per Inside Airbnb neighbourhood).
-- A buurt that lies in several neighbourhoods is split by area.
-- Run after database/preprocess_amsterdam_airbnb.sql and the population import described in docs/airbnb_data_preparation.md.

SET client_encoding TO 'UTF8';

CREATE SCHEMA IF NOT EXISTS amsterdam;

DROP TABLE IF EXISTS amsterdam.neighbourhood_population;
DROP TABLE IF EXISTS amsterdam.buurten;

-- Buurten with population ----------------------------------------------

CREATE TABLE amsterdam.buurten (
    buurtcode  varchar PRIMARY KEY,
    buurt_name varchar,
    population integer,
    geom       geometry(MultiPolygon, 28992)
);

INSERT INTO amsterdam.buurten (buurtcode, buurt_name, population, geom)
SELECT buurtcode, buurtnaam, aantal_inwoners, geom
FROM stats_amsterdam.buurten;

-- CBS writes -99997 when a figure is not available, here for two large water areas.
UPDATE amsterdam.buurten SET population = 0
WHERE population < 0;

CREATE INDEX buurten_geom_idx ON amsterdam.buurten USING GIST (geom);
ANALYZE amsterdam.buurten;

-- Population per neighbourhood -----------------------------------------

CREATE TABLE amsterdam.neighbourhood_population (
    neighbourhood varchar PRIMARY KEY,
    population    double precision        -- has decimals, because buurten are split by surface
);

-- Each buurt adds the share of its population that matches the share
-- of its area lying inside the neighbourhood.
INSERT INTO amsterdam.neighbourhood_population (neighbourhood, population)
SELECT n.neighbourhood,
       sum(b.population * ST_Area(ST_Intersection(b.geom, n.geom)) / ST_Area(b.geom))
FROM amsterdam.neighbourhoods AS n, amsterdam.buurten AS b
WHERE ST_Intersects(b.geom, n.geom)
GROUP BY n.neighbourhood;

-- Check: buurten and total population, and how much of it reached the neighbourhoods.
-- The difference is mainly Weesp, which no Inside Airbnb neighbourhood covers.
SELECT count(*) AS buurten, sum(population) AS population_total
FROM amsterdam.buurten;
SELECT count(*) AS neighbourhoods_with_population,
       sum(population) AS population_in_neighbourhoods,
       min(population) AS smallest_neighbourhood
FROM amsterdam.neighbourhood_population;
