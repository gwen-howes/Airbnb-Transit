# Preparing the Berlin data

This document follows the Berlin data from a raw OpenStreetMap (OSM) extract to a clean table of public transport stops. It records what we looked at, what we decided and why, so that anyone can retrace the steps or simply rerun the scripts. Amsterdam is not covered here.

| What | Details |
|---|---|
| Source | Geofabrik extract `berlin-261210.osm.pbf` (100,471,570 bytes), downloaded on 11 December 2026 |
| Database | PostgreSQL 19.0 with PostGIS 3.7.0, database `SDB2627` |
| Raw tables | Schema `osm_berlin`, five tables in EPSG:4326 (longitude and latitude in degrees) |
| Clean table | `berlin.transit_stops`, 10,472 stops in EPSG:25833 (metres) |
| Scripts | The `ogr2ogr` import command in Section 1 with the settings file `database/osmconf_transit.ini`, `database/preprocess_berlin_stops.sql`, and the checks in `database/checks/` |

## 1. Getting the raw data

The Berlin extract comes from [Geofabrik](https://download.geofabrik.de/europe/germany/berlin.html). We downloaded it on 11 December 2026. We keep it in `data/`, which Git ignores, so the file never lands in the repository and every team member downloads their own copy.

We load the file into PostgreSQL with `ogr2ogr` (GDAL 3.13.3, run from the OSGeo4W Shell that ships with QGIS). First, we create the schema `osm_berlin` in pgAdmin's Query Tool with `CREATE SCHEMA IF NOT EXISTS osm_berlin;`. Then we run this command from the repository folder:

    ogr2ogr --config OSM_CONFIG_FILE database\osmconf_transit.ini -f PostgreSQL PG:"host=localhost port=5432 dbname=SDB2627 user=postgres" data\berlin-261210.osm.pbf -lco SCHEMA=osm_berlin -lco GEOMETRY_NAME=geom -lco SPATIAL_INDEX=GIST -lco OVERWRITE=YES -progress

`-f PostgreSQL` and the `PG:` connection string tell GDAL to write into the database `SDB2627` on the local machine. The options that start with `-lco` are layer creation options. They put the tables into the schema `osm_berlin`, name the geometry column `geom`, build a GiST spatial index on it, and replace any existing table with the same name, so the command can safely be run again. `-progress` shows a progress bar while the file is read. GDAL's OSM driver splits the data into five tables, each with its geometry column and index. On our machine, the import took 1 minute and 35 seconds, measured with the clock before and after the command.

`--config OSM_CONFIG_FILE` points GDAL to our settings file, `database/osmconf_transit.ini`. OSM describes every object with tags such as `railway=tram_stop`. By default, GDAL gives only a few common tags a column of their own and packs all other tags into one text column. Our settings file is a copy of GDAL's default file, `osmconf.ini`, in which the list of point tags (line 40) also names the 11 tags that our stop rules use: `public_transport`, `railway`, `station`, `bus`, `tram`, `subway`, `light_rail`, `train`, `ferry`, `amenity` and `usage`. Each of them becomes a normal column, so the SQL can compare them directly.

| Table | Geometry type | Rows |
|---|---|---|
| `points` | Point | 1,191,642 |
| `lines` | LineString | 638,690 |
| `multipolygons` | MultiPolygon | 700,991 |
| `other_relations` | GeometryCollection | 10,211 |
| `multilinestrings` | MultiLineString | 1,566 |

`database/checks/check_osm_berlin.sql` produces these numbers. The large number of polygons is normal for OSM, because each building is stored as its own polygon.

## 2. A first look at the points table

Public transport stops are points, so `osm_berlin.points` is where we start. `database/checks/explore_berlin_points.sql` shows its 23 columns, its indexes and all points of one real bus stop, Robert-Lück-Straße. The tags from the settings file have their own columns, and every other tag stays in the text column `other_tags`, as a list of `"key"=>"value"` pairs such as `"bench"=>"no","bin"=>"yes","lit"=>"yes"`.

The example stop also shows a problem that shapes everything that follows. Robert-Lück-Straße appears as four points: two `platform` points tagged `highway=bus_stop`, where people wait, and two `stop_position` points, where the buses halt, one for each direction. OSM often maps a stop in this way, so one real stop can be several points in the table.

## 3. How OSM tags a stop

OSM has no single "this is a stop" tag. Depending on who mapped it, a stop may carry `highway=bus_stop`, a `public_transport` tag, a `railway` tag, or a mix of them. To see what we are dealing with, `database/checks/explore_berlin_stop_types.sql` takes every point tagged `highway=bus_stop`, any `public_transport` value, or `railway` set to `station`, `halt` or `tram_stop`, and counts how often each combination of the three tags occurs. It found 27 combinations. The main ones fall into five groups:

| Group | Main combinations (number of points) |
|---|---|
| Bus | `stop_position` + `bus_stop` (4,319), `bus_stop` alone (1,840), `platform` + `bus_stop` (349) |
| Tram | `stop_position` + `railway=tram_stop` (868), `station` + `railway=tram_stop` (47) |
| Rail | `stop_position` + `railway=stop` (832), `station` + `railway=station` (287), `station` + `railway=halt` (69), `station` alone (44) |
| Mode not visible | `stop_position` with no `highway` or `railway` tag (2,276) |
| Not a stop | Entrances, information boards, timetables, a ticket office and similar |

Two details are easy to miss. First, the `railway` key covers everything on rails, trams included. Only `railway=tram_stop` is specific to trams, while `station`, `halt` and `stop` could be a regional train, the S-Bahn or the U-Bahn. Second, the 2,276 points in the "mode not visible" group are not a lost cause. OSM usually names the vehicle in extra tags such as `bus=yes`, `tram=yes`, `train=yes`, `subway=yes` or `light_rail=yes`, and Berlin's S-Bahn stops carry `light_rail=yes` (see, for example, [S Tiergarten](https://www.openstreetmap.org/node/21302157) in OSM). Section 5 uses these tags to give every stop a mode.

That leaves the duplicate problem from Section 2. We could merge the points of one stop into a single point now, or keep them all and merge later if needed. We chose to keep them. Our main measure is the distance from a listing to its nearest stop, and duplicates hardly affect it: the nearest point still belongs to the nearest stop, and the points of one stop lie close together. Duplicates would only distort a count, such as "stops within 500 metres", and we can deal with that when we get there.

## 4. Finding the Berlin boundary

So that only stops inside Berlin are counted, we need Berlin's border as a polygon. Berlin is a city and a federal state at the same time, so OSM stores its border as an administrative boundary at `admin_level=4`, the level used for German states. `database/checks/explore_berlin_boundary.sql` searches the raw polygons for it and measures its area.

It finds exactly one match: OSM relation 62422, a MultiPolygon covering 890.69 km². The area is measured after converting the polygon with `ST_Transform` to EPSG:25833, which measures in metres (see Section 5). That step matters because the raw coordinates are in degrees, which cannot be used to measure areas. The result agrees with Berlin's official size of roughly 891 km² ([Berlin Business Location Center](https://www.businesslocationcenter.de/en/business-location/berlin-at-a-glance/surface-area-of-berlin), citing the Berlin-Brandenburg Statistics Office), so relation 62422 serves as the city border from here on.

## 5. Building the clean stop table

`database/preprocess_berlin_stops.sql` turns all of the above into one table, `berlin.transit_stops`. It can be run as often as needed, since it drops and rebuilds the table each time.

The script first creates the table with `CREATE TABLE`. Besides `osm_id`, `name`, `mode` and `geom`, the table at first also holds the tag columns that decide the mode. Then `INSERT INTO … SELECT` copies every point that is tagged `highway=bus_stop`, has `public_transport` set to `stop_position`, `platform` or `station`, or has `railway` set to `station`, `halt`, `stop` or `tram_stop`. The point also has to lie inside the Berlin boundary from Section 4, which `ST_Within` checks against relation 62422, joined in the same query.

Each stop then gets a mode. The script runs one `UPDATE` statement per rule, from top to bottom. Each statement only changes stops whose mode is still empty (`mode IS NULL`), so the first rule that matches decides the mode:

| Order | Rule | Mode |
|---|---|---|
| 1 | `railway=tram_stop` or `tram=yes` | `tram` |
| 2 | `subway=yes` or `station=subway` | `subway` (U-Bahn) |
| 3 | `light_rail=yes` or `station=light_rail` | `light_rail` (S-Bahn) |
| 4 | `train=yes`, or `railway` is `station`, `halt` or `stop` | `train` |
| 5 | `highway=bus_stop` or `bus=yes` | `bus` |
| 6 | `ferry=yes` | `ferry` |
| 7 | none of the above | `unknown` |

The order is deliberate. Berlin's S-Bahn stops are often tagged `train=yes` and `light_rail=yes` at the same time, so the light-rail rule has to come before the train rule. Once every stop has its mode, `ALTER TABLE` removes the tag columns again, so the finished table has just four columns: `osm_id`, `name`, `mode` and `geom`.

While the points are copied, the script converts them from EPSG:4326 to EPSG:25833 (ETRS89 / UTM zone 33N). This system measures in metres and covers 12° to 18° East, which includes Berlin, so every distance we compute later comes out directly in metres. The table has `osm_id` as its primary key and a GiST index on `geom`, which in PostGIS is an R-tree built on PostgreSQL's GiST framework. The index will speed up the nearest-stop queries we plan to run.

## 6. Two surprises: ferries and tourist stops

The first version of the script had no ferry rule. It produced 10,495 stops, 75 of them with the mode `unknown`. Grouping those 75 by their tags (`database/checks/explore_berlin_unknown_stops_grouped.sql`) showed where they came from:

| What they were | Stops |
|---|---|
| Ferry stops (`ferry=yes`) | 63 |
| Tourist services (`usage=tourism`) | 6 |
| No tag that names a mode | 6 |

The ferries are a mix. Some belong to BVG, Berlin's public transport company, and run as regular lines such as the F11. Their tags show this: several carry a BVG stop number (`ref:BVG`), and one links to the Wikipedia page of ferry line F11. Others are piers for sightseeing boats. Since the map can filter by mode later, we kept them all and added rule 6 for them.

The tourist services are a different story. They are not regular public transport, so the script now removes every stop tagged `usage=tourism`, whatever its mode. That removed 23 stops in total: the 6 unknown ones, 3 bus stops and 14 train stops. The table went from 10,495 to 10,472 stops, with 6 left as `unknown`.

Both checks on the unknown stops now show the table after this fix, so they return the 6 remaining stops rather than the original 75.

## 7. Result, limits and how to rerun

The clean table `berlin.transit_stops` holds 10,472 stops:

| Mode | Stops |
|---|---|
| `bus` | 8,330 |
| `tram` | 905 |
| `subway` (U-Bahn) | 587 |
| `light_rail` (S-Bahn) | 456 |
| `train` | 125 |
| `ferry` | 63 |
| `unknown` | 6 |

### Known limits

The table is ready for the next steps, but it has a few gaps that we know about:

- **Duplicates stay in.** One real stop can still appear as several points, as explained in Sections 2 and 3.
- **One mode per stop.** A stop served by trams and buses gets only the first matching mode from the table in Section 5, which is `tram` in that case.
- **Six stops have no mode.** Their tags do not say which vehicle stops there, so they remain `unknown`.
- **Points only.** The table is built from OSM points. Stops drawn only as lines or areas are missing, such as some platforms. The S-Bahn platform at [Friedrichstraße](https://www.openstreetmap.org/relation/11762779), for example, is an area in OSM.
- **Volunteer data.** OSM is mapped by volunteers, so tags can be missing or used in different ways. The table shows Berlin as mapped in the extract we downloaded on 11 December 2026.

### How to rerun

You need PostgreSQL with PostGIS, a database called `SDB2627` with the extension enabled (`CREATE EXTENSION postgis;`), and `ogr2ogr`, which comes with QGIS. Then follow these steps from the repository folder:

1. **Download the extract** from [Geofabrik](https://download.geofabrik.de/europe/germany/berlin.html) into `data/`. If your file has a different name than `berlin-261210.osm.pbf`, use your file name in the import command in Section 1.
2. **Import it** by creating the schema `osm_berlin` and running the `ogr2ogr` command from Section 1 in the OSGeo4W Shell. The command needs the settings file `database/osmconf_transit.ini` from the repository. On macOS or Linux, run the same command in a normal terminal with GDAL installed, and write the file paths with `/` instead of `\`.
3. **Build the clean table** with `database/preprocess_berlin_stops.sql`. In pgAdmin, open the Query Tool on `SDB2627`, load the file and press F5. The last result shows the number of stops per mode.
4. **Run the checks** in `database/checks/` whenever you want to see the numbers from this document again. The two files on unknown stops need the clean table from step 3. All other checks only need the import from step 2.

If you prefer the command line, every SQL file also runs with psql, for example:

    psql -h localhost -U postgres -d SDB2627 -f database/preprocess_berlin_stops.sql

psql and `ogr2ogr` both need the password of the PostgreSQL user `postgres`. You can set it once per command window with the `PGPASSWORD` variable, or store it in a [password file](https://www.postgresql.org/docs/current/libpq-pgpass.html) so that you never have to type it again.
