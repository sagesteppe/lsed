# Accessibility of units over the network (A)

Finds the travel time from the **origin** (field office / trailhead) to
each survey unit. The route drives the roads, walks the trails, then
transitions to the raster for a Tobler rate to the unit centroid. Each
unit is joined to its `k` nearest **origin-reachable** nodes and takes
the cheapest total route. A unit beside an isolated trail fragment
therefore bushwhacks to the usable network, at a finite cost, instead of
coming back `NA`. It can also enter via a connected trail it passes
rather than a dead-end stub. The function returns the units with a
rescaled score *and* the augmented graph (with units as nodes), so
[`complementarity`](https://sagesteppe.github.io/lsed/reference/complementarity.md)
runs on the same structure.

## Usage

``` r
accessibility(
  lines,
  patches,
  dem = NULL,
  origins = NULL,
  k = 3,
  road_speed = 30,
  trail_speed = 4,
  snap = 1,
  connect = 50,
  speeds = osm_speeds,
  offtrail_speed = 5,
  offtrail_penalty = 0.5,
  invert = TRUE
)
```

## Arguments

- lines:

  Road/trail sf lines (see
  [`build_network`](https://sagesteppe.github.io/lsed/reference/build_network.md)).

- patches:

  sf points or polygons. Polygons are reduced to centroids.

- dem:

  Optional elevation `SpatRaster` (same CRS) for the Tobler hop slope.
  Without it the hop uses `offtrail_speed` on the flat.

- origins:

  Trip start as sf point(s), typically the **field office**. It is
  snapped free to the nearest road, after which road driving accrues
  time (often the dominant cost). `NULL` (default) treats every road
  node as a zero-cost origin, which gives the "distance from the road
  network" and ignores the drive.

- k:

  Nearest origin-reachable nodes each unit may enter through (default
  `3`). The route uses whichever minimises drive/walk + hop.

- road_speed, trail_speed, snap, connect, speeds:

  Passed to
  [`build_network`](https://sagesteppe.github.io/lsed/reference/build_network.md).
  `speeds` is the per-`highway` km/h lookup (default
  [`osm_speeds`](https://sagesteppe.github.io/lsed/reference/osm_speeds.md)),
  and `connect` bridges trailhead gaps.

- offtrail_speed:

  Unpenalised flat-ground off-trail speed in km/h when `dem` is absent
  (default `5`, ~Tobler on the level).

- offtrail_penalty:

  Multiplier on the off-trail hop speed (default `0.5`). Cross-country
  travel through brush/talus is slower than the slope-only Tobler ideal,
  so this keeps trails faster than bushwhacking. `1` removes the
  penalty.

- invert:

  If `TRUE` (default), the returned `A` is \\1 - \tilde t\\ (accessible
  = high), the index form. Raw hours are kept in `access_hr`.

## Value

A list. `patches` holds the input units plus `access_hr` and `A`. `net`
is the augmented `build_network` list. `patch_nodes` holds the unit
vertex names, for reuse by
[`complementarity`](https://sagesteppe.github.io/lsed/reference/complementarity.md).

## Examples

``` r
if (FALSE) { # \dontrun{
lines <- osm_access(c(-105.6, 39.0, -105.4, 39.2), crs = 32613)
units <- sf::st_as_sf(
  data.frame(lon = c(-105.55, -105.50), lat = c(39.05, 39.10)),
  coords = c("lon", "lat"), crs = 4326
)
office <- sf::st_as_sf(
  data.frame(lon = -105.52, lat = 39.02),
  coords = c("lon", "lat"), crs = 4326
)
acc <- accessibility(lines, units, origins = office)
acc$patches[, c("access_hr", "A")]
} # }
```
