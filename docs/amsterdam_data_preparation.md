# Preparing the Amsterdam data

This document follows the Amsterdam data from a raw OpenStreetMap (OSM) extract to a clean table of public transport stops. It uses the same method as [the Berlin preparation](berlin_data_preparation.md), so it explains in detail only what is different for Amsterdam.

| What | Details |
|---|---|
| Source | Geofabrik extract `noord-holland-261218.osm.pbf` (191,192,158 bytes), downloaded on 19 December 2026 |
| Database | PostgreSQL 19.0 with PostGIS 3.7.0, database `SDB2627` |
| Raw tables | Schema `osm_amsterdam`, five tables in EPSG:4326 (longitude and latitude in degrees) |
| Clean table | `amsterdam.transit_stops`, 2,907 stops in EPSG:28992 (metres) |
| Scripts | The `ogr2ogr` import command in Section 1 with the settings file `database/osmconf_transit.ini`, `database/preprocess_amsterdam_stops.sql`, and the checks listed in Section 6 |

## 1. Getting the raw data

Geofabrik offers no extract for Amsterdam alone. The smallest file that contains the city is the one for the province of Noord-Holland (North Holland), so we import the whole province and cut Amsterdam out of it later. The file is kept in `data/`, which Git ignores.

We first create the schema `osm_amsterdam` in pgAdmin's Query Tool with `CREATE SCHEMA IF NOT EXISTS osm_amsterdam;`. Then we run the same `ogr2ogr` command as for Berlin, with only the input file and the schema changed:

    ogr2ogr --config OSM_CONFIG_FILE database\osmconf_transit.ini -f PostgreSQL PG:"host=localhost port=5432 dbname=SDB2627 user=postgres" data\noord-holland-261218.osm.pbf -lco SCHEMA=osm_amsterdam -lco GEOMETRY_NAME=geom -lco SPATIAL_INDEX=GIST -lco OVERWRITE=YES -progress

The meaning of each option, including the settings file `database/osmconf_transit.ini`, is explained in Section 1 of the Berlin document. On our machine, the import took 3 minutes and 17 seconds, measured with the clock before and after the command.

GDAL printed the warning "Non closed ring detected" nine times. It means that nine polygons in the file have an outline that does not end where it starts, and GDAL closes such rings by default. The Berlin import showed no such warning. These polygons are most likely areas that cross the edge of the extract and were cut when Geofabrik made the file. Section 3 checks that the Amsterdam boundary is not one of them.

| Table | Geometry type | Rows |
|---|---|---|
| `points` | Point | 2,166,779 |
| `multipolygons` | MultiPolygon | 2,010,462 |
| `lines` | LineString | 546,718 |
| `multilinestrings` | MultiLineString | 8,134 |
| `other_relations` | GeometryCollection | 3,972 |

`database/checks/check_osm_amsterdam.sql` produces these numbers.

## 2. A different coordinate system

For Berlin we use EPSG:25833 (ETRS89 / UTM zone 33N), which measures in metres and covers 12° to 18° East. Amsterdam lies at about 4.9° East, outside that zone, so distances there would be distorted. We therefore use EPSG:28992 (Amersfoort / RD New), the national grid of the Netherlands. It also measures in metres, so distances in both cities can be compared, and Dutch government data is usually published in this system as well.

## 3. Finding the Amsterdam boundary

Amsterdam is a municipality (*gemeente* in Dutch), and OSM stores Dutch municipal borders at `admin_level=8`. `database/checks/explore_amsterdam_boundary.sql` searches the raw polygons for an administrative boundary at this level with the name Amsterdam. It measures the area after converting the polygon with `ST_Transform` to EPSG:28992, which measures in metres, and it also tests the polygon with `ST_IsValid`, because of the warnings in Section 1.

It finds exactly one match: OSM relation 47811, a valid MultiPolygon covering 243.63 km². This agrees with the official area of the municipality, 243.65 km² ([Wikipedia](https://wikiwand.com/simple/Amsterdam)). Some sources still give 219.32 km², which is the area before the town of Weesp became part of Amsterdam on 24 March 2022 ([Wikipedia](https://en.wikipedia.org/wiki/Weesp)). The OSM boundary therefore includes Weesp. Relation 47811 serves as the city border from here on.

## 4. How the stops are tagged

Because the extract covers the whole province, `database/checks/explore_amsterdam_stop_types.sql` counts tag combinations only for points inside relation 47811. It joins the points with the boundary in its `FROM` clause and keeps the points for which `ST_Within` is true. Besides the three tags used for Berlin, it also looks at `amenity=ferry_terminal`, because Amsterdam has many ferries across the IJ, the river behind the central station.

The query found 20 combinations with 2,907 points in total. Three differences from Berlin stand out:

- **Bus stops are mapped differently.** In Berlin the most common bus stop is a `stop_position` with `highway=bus_stop`. In Amsterdam it is a `platform` with `highway=bus_stop` (1,157 points). The stop filter from Berlin already accepts both.
- **Ferry stops carry their own tag.** 41 points are tagged `amenity=ferry_terminal`, and 9 of them have no other stop tag at all. The Berlin rules would miss these, so both the stop filter and the ferry rule were extended.
- **A few tags are used in unusual ways**, such as `railway=bus_stop` on two points. These are small mapping mistakes. The points are still stops, and the mode rules sort them out.

## 5. Building the clean stop table

`database/preprocess_amsterdam_stops.sql` builds `amsterdam.transit_stops` in the same way as the Berlin script, with the same four columns, the same primary key and the same GiST index. It differs in four places: it reads from `osm_amsterdam`, it uses relation 47811 as the boundary, it converts the points to EPSG:28992, and it also accepts points tagged `amenity=ferry_terminal`.

The mode rules are the same as in Section 5 of the Berlin document, except for rule 6:

| Order | Rule | Mode |
|---|---|---|
| 6 | `ferry=yes` or `amenity=ferry_terminal` | `ferry` |

Stops tagged `usage=tourism` are removed, as in Berlin, so that both cities follow the same rules.

## 6. Result, limits and how to rerun

The clean table `amsterdam.transit_stops` holds 2,907 stops:

| Mode | Stops |
|---|---|
| `bus` | 2,178 |
| `tram` | 488 |
| `subway` (metro) | 110 |
| `train` | 72 |
| `ferry` | 50 |
| `unknown` | 9 |

No stop has the mode `light_rail`. Amsterdam's rail lines are tagged as tram, metro or train in OSM, so this is expected. There are 50 ferry stops, nine more than the 41 points tagged `amenity=ferry_terminal`, because some ferry stops are only tagged `ferry=yes`.

### Known limits

The limits listed in the Berlin document apply here as well: duplicate points for one stop stay in, each stop gets only one mode, the table is built from points only, and OSM is mapped by volunteers. Two points are specific to Amsterdam:

- **Nine stops have no mode.** `database/checks/explore_amsterdam_unknown_stops.sql` shows that all nine are platforms without any tag that names a vehicle. Some names suggest tram stops, such as Muntplein and Vijzelgracht, and two are called *Calamiteitenhalte* (Dutch for "emergency stop"). We did not guess a mode from the names, so these stops remain `unknown`, as in Berlin.
- **Weesp is included.** The boundary covers the current municipality, including Weesp. Other datasets about Amsterdam may be older than 2022 and leave Weesp out, which has to be checked whenever data is joined with this table.

### How to rerun

You need the same software as for Berlin (see the Berlin document). Then follow these steps from the repository folder:

1. **Download the extract** for Noord-Holland from [Geofabrik](https://download.geofabrik.de/europe/netherlands.html) into `data/`. If your file has a different name than `noord-holland-261218.osm.pbf`, use your file name in the import command in Section 1.
2. **Import it** by creating the schema `osm_amsterdam` and running the `ogr2ogr` command from Section 1 in the OSGeo4W Shell. The command needs the settings file `database/osmconf_transit.ini` from the repository.
3. **Build the clean table** with `database/preprocess_amsterdam_stops.sql`, in pgAdmin's Query Tool or with psql. The last result shows the number of stops per mode.
4. **Run the checks** `database/checks/check_osm_amsterdam.sql`, `explore_amsterdam_boundary.sql`, `explore_amsterdam_stop_types.sql` and `explore_amsterdam_unknown_stops.sql` to see the numbers from this document again. The check on unknown stops needs the clean table from step 3, and the other three only need the import from step 2.
