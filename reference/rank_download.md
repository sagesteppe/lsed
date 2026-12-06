# Acquire every external input for the unit ranking (download module)

The data-acquisition half of the unit ranking. It is kept separate from
the calculation, so the slow, network-bound, API-dependent work runs
once and its outputs can be re-used. It overlaps the two large
downloads. GBIF's bulk download is **requested** first and prepared
server-side while we wait. The OSM road/trail network is fetched in that
window. Only then do we come **back** to collect the finished GBIF
archive. The GBIF prep time is therefore spent fetching OSM, not idling.

## Usage

``` r
rank_download(
  patches,
  origin,
  crs = NULL,
  taxon_key = 7707728,
  basis = c("PRESERVED_SPECIMEN", "HUMAN_OBSERVATION"),
  year_from = 1990,
  coord_uncertainty_max = NA,
  gbif_path = "data/gbif_records.gpkg",
  osm_path = "data/osm_network.gpkg",
  eps_km = 5,
  buffer_m = 1500,
  ...
)
```

## Arguments

- patches:

  sf units (points/polygons) that scope both pulls.

- origin:

  Trip origin for accessibility, as an sf point or `c(lon, lat)` (see
  [`osm_network_for`](https://sagesteppe.github.io/lsed/reference/osm_network_for.md)).

- crs:

  Planar working CRS (metres). Defaults to the units' CRS.

- taxon_key, basis, year_from, coord_uncertainty_max:

  GBIF filters
  ([`gbif_request`](https://sagesteppe.github.io/lsed/reference/gbif_request.md)).

- gbif_path, osm_path:

  Output GeoPackages for the records and the network.

- eps_km, buffer_m:

  Cluster-scoping for the OSM pull
  ([`osm_network_for`](https://sagesteppe.github.io/lsed/reference/osm_network_for.md)).

- ...:

  Further arguments to
  [`osm_network_for`](https://sagesteppe.github.io/lsed/reference/osm_network_for.md)
  (e.g. `connect_roads`, `endpoint`, `contact`, `pause`).

## Value

A list with `records` (GBIF sf), `network` (OSM sf), `origin` (sf
point), `clusters`, and `doi`. This is everything the calculation step
needs.

## Details

Needs a GBIF account (see
[`gbif_request`](https://sagesteppe.github.io/lsed/reference/gbif_request.md)).
Everything is written to disk (GeoPackages), so a later `rank`
calculation reads files, not live APIs.

## See also

[`gbif_request`](https://sagesteppe.github.io/lsed/reference/gbif_request.md),
[`osm_network_for`](https://sagesteppe.github.io/lsed/reference/osm_network_for.md),
[`rank_index`](https://sagesteppe.github.io/lsed/reference/rank_index.md)

## Examples

``` r
if (FALSE) { # \dontrun{
pts <- sf::st_as_sf(
  data.frame(lon = c(-105.55, -105.50), lat = c(39.05, 39.10)),
  coords = c("lon", "lat"), crs = 4326
)
office <- c(-105.52, 39.02) # trip origin (lon, lat)
# pulls GBIF records + the OSM network in parallel; writes both GeoPackages
inputs <- rank_download(pts, office, crs = 32613)
} # }
```
