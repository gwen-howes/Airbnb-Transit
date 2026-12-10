# Airbnb and Public Transport Accessibility

**Geospatial Databases — Winter Semester 2026/27**  
Freie Universität Berlin

## Project Overview

This project investigates the spatial relationship between Airbnb listings and public transportation infrastructure in Berlin and Amsterdam through an interactive web application.

## Research Question

How do Airbnb prices and listing concentrations vary with proximity to public transportation in Berlin and Amsterdam, and which neighbourhoods have the highest concentration of short-term rentals?

## Data Sources

- Inside Airbnb — Airbnb listings and neighbourhood boundaries
- OpenStreetMap — Public transportation infrastructure

## Proposed Technology Stack

- PostgreSQL and PostGIS
- Python and GeoPandas
- Flask
- Leaflet.js
- HTML, CSS and JavaScript

## Project Structure

| Directory | Responsibility |
|---|---|
| `database/` | Data acquisition, preprocessing and database setup |
| `backend/` | Spatial queries, analysis and API development |
| `frontend/` | Interactive maps, filters and visualizations |
| `contracts/` | Shared database schema and API specifications |
| `docs/` | Project documentation |
| `data/` | Local datasets |

## Development Workflow

The project is divided into three independently developed components:

1. Data engineering and database
2. Spatial analysis and backend
3. Frontend and visualization

Database schemas and API interfaces will be agreed upon before implementation. Mock data will allow components to be developed and tested independently before integration.

## Deadlines

- Project submission: January 28, 2027
- Project presentation: February 4, 2027