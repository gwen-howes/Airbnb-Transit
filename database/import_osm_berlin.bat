@echo off
rem Imports the Berlin OpenStreetMap extract into the schema osm_berlin of the database SDB2627.
rem Run this file from the OSGeo4W Shell while inside the repository folder.
rem Before running it, set the password in the same window with: set PGPASSWORD=yourpassword

set "PSQL=C:\Program Files\PostgreSQL\19\bin\psql.exe"
set "PBF=data\berlin-261210.osm.pbf"
set "LOG=logs\import_osm_berlin_log.txt"

rem Create the schema that holds the raw OSM layers, if it does not exist yet.
"%PSQL%" -h localhost -U postgres -d SDB2627 -c "CREATE SCHEMA IF NOT EXISTS osm_berlin;" > "%LOG%" 2>&1

rem Import all OSM layers (points, lines, multilinestrings, multipolygons, other_relations)
rem with a geometry column called geom and a spatial GiST index on it.
ogr2ogr -f PostgreSQL PG:"host=localhost port=5432 dbname=SDB2627 user=postgres" "%PBF%" -lco SCHEMA=osm_berlin -lco GEOMETRY_NAME=geom -lco SPATIAL_INDEX=GIST -overwrite -gt 65536 -progress >> "%LOG%" 2>&1

echo Finished. See %LOG%