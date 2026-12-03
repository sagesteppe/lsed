# Geographic distance from known populations (Dg)

Straight-line distance to the nearest source, rescaled to \\\[0, 1\]\\.

## Usage

``` r
geo_distance(sources, template, invert = FALSE)
```

## Arguments

- sources:

  Source features (sf or `SpatVector`), as points, lines or polygons.

- template:

  `SpatRaster` giving the output grid.

- invert:

  If `TRUE`, return \\1 - \tilde d\\ (near = high), the index form.

## Value

A single-layer `SpatRaster` on \\\[0, 1\]\\.
