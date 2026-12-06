# Contract an OSM network to junction-to-junction edges

Collapses raw OSM lines into one edge per junction-to-junction run, for
calculation speed. It uses sfnetworks. The lines are subdivided at
interior junctions, and then `to_spatial_smooth` drops degree-2 nodes.
This happens only within a single `require_equal` class, so
motorway/primary/secondary/path boundaries survive and can carry
different speeds later. The contraction is distance-preserving, because
a smoothed edge's length is the sum of the run it replaces.

## Usage

``` r
contract_network(lines, require_equal = "highway")
```

## Arguments

- lines:

  Road/trail sf lines with a `highway` (and `class`) column, e.g. from
  [`osm_access`](https://sagesteppe.github.io/lsed/reference/osm_access.md).

- require_equal:

  Edge attribute that must match for two edges to be smoothed together
  (default `"highway"`, so edges are never merged across road classes).

## Value

The contracted sf lines (one feature per junction-to-junction run), with
`highway`/`class` preserved. Write this to disk and feed it to
[`accessibility`](https://sagesteppe.github.io/lsed/reference/accessibility.md).

## Examples

``` r
if (FALSE) { # \dontrun{
# roads + trails pulled from OSM, collapsed to junction-to-junction edges
lines <- osm_access(c(-105.6, 39.0, -105.4, 39.2), crs = 32613)
edges <- contract_network(lines)
} # }
```
