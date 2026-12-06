# Geographic distance from known populations (Dg)

Straight-line distance to the nearest source, rescaled to \\\[0, 1\]\\.
Just a rescaling wrapper around terra::distance.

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

## Examples

``` r
# \donttest{
template <- terra::rast(
  nrows = 20, ncols = 20, xmin = 0, xmax = 2000, ymin = 0, ymax = 2000,
  crs = "EPSG:32613"
)
pops <- sf::st_as_sf(
  data.frame(x = c(500, 1500), y = c(500, 1500)),
  coords = c("x", "y"), crs = 32613
)
Dg <- geo_distance(pops, template, invert = TRUE) # near a population = high
# }
```
