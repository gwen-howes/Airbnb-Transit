-- Builds berlin.planning_areas (the 542 LOR planning areas with their population on 30 June 2026)
-- and berlin.neighbourhood_population (population per Inside Airbnb neighbourhood).
-- A planning area that lies in several neighbourhoods is split by area.
-- Run after database/preprocess_berlin_airbnb.sql and the population import described in docs/airbnb_data_preparation.md.

SET client_encoding TO 'UTF8';

CREATE SCHEMA IF NOT EXISTS berlin;

DROP TABLE IF EXISTS berlin.neighbourhood_population;
DROP TABLE IF EXISTS berlin.planning_areas;

-- Planning areas with population ---------------------------------------

CREATE TABLE berlin.planning_areas (
    plr_id     varchar PRIMARY KEY,   -- 8-digit planning area id, for example 01100101
    plr_name   varchar,
    bzr_name   varchar,
    population integer,
    geom       geometry(MultiPolygon, 25833)
);

-- Sheet T1 splits the id into four code columns (field1 to field4), with the population in field5.
-- Joining the four codes gives the id. Title and total rows match no planning area and drop out.
INSERT INTO berlin.planning_areas (plr_id, plr_name, bzr_name, population, geom)
SELECT a.plr_id, a.plr_name, a.bzr_name,
       CAST(t.field5 AS integer),           -- the sheet was imported as text
       a.geom
FROM stats_berlin.planning_areas AS a, stats_berlin.population_t1 AS t
WHERE a.plr_id = t.field1 || t.field2 || t.field3 || t.field4;

CREATE INDEX planning_areas_geom_idx ON berlin.planning_areas USING GIST (geom);
ANALYZE berlin.planning_areas;

-- Population per neighbourhood -----------------------------------------

CREATE TABLE berlin.neighbourhood_population (
    neighbourhood varchar PRIMARY KEY,
    population    double precision        -- has decimals, because areas are split by surface
);

-- Each planning area adds the share of its population that matches the share
-- of its area lying inside the neighbourhood.
INSERT INTO berlin.neighbourhood_population (neighbourhood, population)
SELECT n.neighbourhood,
       sum(a.population * ST_Area(ST_Intersection(a.geom, n.geom)) / ST_Area(a.geom))
FROM berlin.neighbourhoods AS n, berlin.planning_areas AS a
WHERE ST_Intersects(a.geom, n.geom)
GROUP BY n.neighbourhood;

-- Check: planning areas and total population, and how much of it reached the neighbourhoods.
SELECT count(*) AS planning_areas, sum(population) AS population_total
FROM berlin.planning_areas;
SELECT count(*) AS neighbourhoods_with_population,
       sum(population) AS population_in_neighbourhoods,
       min(population) AS smallest_neighbourhood
FROM berlin.neighbourhood_population;
