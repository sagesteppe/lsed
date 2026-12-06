# Build a travel-time graph from road/trail linestrings

Build a travel-time graph from road/trail linestrings

## Usage

``` r
build_network(
  lines,
  road_speed = 30,
  trail_speed = 4,
  snap = 1,
  connect = 50,
  speeds = osm_speeds
)
```

## Arguments

- lines:

  sf LINESTRINGs in a projected CRS (metres), with a `class` column
  ("road"/"trail").
  [`osm_access`](https://sagesteppe.github.io/lsed/reference/osm_access.md)
  output fits directly.

- road_speed, trail_speed:

  Fallback class speeds in km/h (defaults 30, 4) for a `highway` tag not
  listed in `speeds`.

- snap:

  Tight grid (metres) that segment endpoints snap to when forming nodes
  (default 1). This is within-class noding, so parallel
  switchbacks/lanes are not fused.

- connect:

  Liberal tolerance (metres, default 50) for bridging a **stub end** of
  one class to the nearest node of the *other* class. This closes
  trailhead gaps where a trail dead-ends near a road (or a road near a
  trail) without a shared OSM node. Set `0` to disable. Only degree-1
  ends are bridged, so it never fuses same-class features.

- speeds:

  Named per-`highway` speed lookup in km/h (default
  [`osm_speeds`](https://sagesteppe.github.io/lsed/reference/osm_speeds.md)).
  Each contracted edge is single-`highway`, so one speed applies. Edge
  weight is `length / speed`. Change `speeds` and rebuild (cheap) to
  re-time without re-pulling or re-contracting.

## Value

A list. `graph` is an undirected igraph with edge `weight` in hours,
edge `class` (road, trail or connect) and vertex coords `x`/`y`. `nodes`
is a data.frame of node `name`, `x` and `y`.

## Examples

``` r
if (FALSE) { # \dontrun{
lines <- osm_access(c(-105.6, 39.0, -105.4, 39.2), crs = 32613)
net <- build_network(lines) # undirected igraph, edge weights in hours
} # }
```
