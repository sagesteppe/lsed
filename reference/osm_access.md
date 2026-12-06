# Fetch the OSM access network (roads + trails) for a domain

A convenience fetcher for the **A** (accessibility) and **C**
(complementarity) terms. It pulls the OpenStreetMap highway network
inside a bounding box from an Overpass endpoint. It returns the network
as sf lines, ready to pass as `sources` to
[`cost_distance`](https://sagesteppe.github.io/lsed/reference/cost_distance.md).
OpenTrailMap and similar viewers are just renderers of this same OSM
data.

## Usage

``` r
osm_access(
  bbox,
  crs = NULL,
  roads = c("motorway", "trunk", "primary", "secondary", "tertiary", "unclassified",
    "residential", "service", "living_street", "road"),
  trails = c("path", "footway", "track", "bridleway", "cycleway", "steps"),
  path = NULL,
  cache_dir = NULL,
  overwrite = FALSE,
  endpoint = "https://overpass-api.de/api/interpreter",
  contact = NULL,
  tiles = 1L,
  exclude = NULL,
  pause = 1,
  max_tries = 4L,
  timeout = 50
)
```

## Arguments

- bbox:

  The domain, as an sf/terra object (its extent is used) or a numeric
  `c(xmin, ymin, xmax, ymax)` in lon/lat (EPSG:4326).

- crs:

  Output CRS (anything
  [`sf::st_crs`](https://r-spatial.github.io/sf/reference/st_crs.html)
  accepts). Defaults to the input object's CRS, else lon/lat.

- roads, trails:

  OSM `highway` values to treat as each class. The returned lines carry
  a `class` column ("road"/"trail"). Set either to `character(0)` to
  skip it.

- path:

  File to write the merged network to (GeoPackage). `NULL` (default)
  writes `osm_access.gpkg` in the working directory.

- cache_dir:

  Directory for per-tile checkpoints (one `.rds` per tile). `NULL`
  (default) uses a folder named after `path` beside it. Existing tiles
  here are reused unless `overwrite = TRUE`. Delete it to force a fresh
  pull.

- overwrite:

  Refetch and overwrite cached tiles (default `FALSE`).

- endpoint:

  Overpass API URL (default the public instance). Override it for your
  own.

- contact:

  Optional contact string appended to the User-Agent (opt-in, e.g. a
  project URL or email you choose to share). `NULL` sends none.

- tiles:

  Split the bbox into a `tiles` x `tiles` grid of requests (default
  `1`).

- exclude:

  Optional geometry (sf/sfc, any CRS) of ground already covered
  elsewhere. Any tile falling *entirely* within it is skipped and never
  fetched, so overlapping pulls don't re-query the API. Its benefit
  grows as tiles shrink toward the excluded regions' size.

- pause:

  Minimum seconds between requests (default `1`). It is also the base of
  the retry backoff.

- max_tries:

  Attempts per tile before giving up (default `4`).

- timeout:

  Overpass server-side `[timeout:]` seconds (default `50`).

## Value

An sf object of `LINESTRING`s with `osm_id`, `highway` and `class`
columns, in `crs`. The attributes are `timestamp` (OSM base time) and
`path` (where it was written). Pass it straight to
[`cost_distance`](https://sagesteppe.github.io/lsed/reference/cost_distance.md)
as `sources`.

## Details

**Be a good citizen.** Public Overpass instances are a shared,
volunteer-run resource with a tight usage policy. This helper makes only
modest promises and tries to behave:

- **Batches** a large domain into `tiles`^2 smaller queries rather than
  one giant one.

- **Checkpoints** every tile to `cache_dir` the moment it returns. On a
  re-run it **skips** any tile already cached, so an interrupted or
  retried pull resumes instead of re-hammering the API.

- **Breathes** between calls (`req_throttle`) and **backs off**
  exponentially on transient failures / rate limits (429/502/503/504,
  honouring any `Retry-After`).

- Sends a plain **User-Agent** and never your identity. If you have a
  contact address you are willing to share per OSM etiquette, pass it in
  `contact`. It is *opt-in* and never read from your session.

For large requests, run your **own Overpass instance** (or a provider
you have an account with) and point `endpoint` at it. Do not hammer the
public API.

Data is \\\copyright\\ OpenStreetMap contributors, under the **ODbL**.
Attribute it. Snapshot the result (the `timestamp` attribute records the
OSM base time) so analyses stay reproducible as OSM changes.

## Examples

``` r
if (FALSE) { # \dontrun{
# roads + trails for a small lon/lat bbox, reprojected to UTM 13N
net <- osm_access(c(-105.6, 39.0, -105.4, 39.2), crs = 32613)
table(net$class)
} # }
```
