# Signed residuals between observed occurrence and predicted suitability

The residual is the difference \\y - \hat p\\ on the suitability
(probability) scale, so it can be kriged and added straight back onto a
prediction (see `apply_residual_correction`). A POSITIVE residual is a
site the model UNDER-rates (observed exceeds predicted).

## Usage

``` r
point_residuals(points, observed, predicted, layer = 1)
```

## Arguments

- points:

  An `sf` point layer.

- observed:

  Column name in `points`, or a numeric 0/1 vector, of the observed
  occurrence.

- predicted:

  The predicted suitability, as a `terra` `SpatRaster` (sampled at the
  points), a column name in `points`, or a numeric vector.

- layer:

  For a raster `predicted`, the layer to sample, by name or index
  (default the first).

## Value

`points` with added columns `pred` and `resid`.

## Examples

``` r
set.seed(1)
pts <- sf::st_as_sf(
  data.frame(
    lon = runif(20, -105.6, -105.5), lat = runif(20, 39.0, 39.1),
    observed = rbinom(20, 1, 0.3), p = runif(20)
  ),
  coords = c("lon", "lat"), crs = 4326
)
# `predicted` here is a column; it can also be a SpatRaster or a numeric vector
head(point_residuals(pts, observed = "observed", predicted = "p"))
#> Simple feature collection with 6 features and 4 fields
#> Geometry type: POINT
#> Dimension:     XY
#> Bounding box:  xmin: -105.5798 ymin: 39.01256 xmax: -105.5092 ymax: 39.09347
#> Geodetic CRS:  WGS 84
#>   observed         p                   geometry      pred       resid
#> 1        1 0.9128759 POINT (-105.5734 39.09347) 0.9128759  0.08712408
#> 2        0 0.2936034 POINT (-105.5628 39.02121) 0.2936034 -0.29360337
#> 3        1 0.4590657 POINT (-105.5427 39.06517) 0.4590657  0.54093427
#> 4        0 0.3323947 POINT (-105.5092 39.01256) 0.3323947 -0.33239467
#> 5        0 0.6508705 POINT (-105.5798 39.02672) 0.6508705 -0.65087047
#> 6        1 0.2580168 POINT (-105.5102 39.03861) 0.2580168  0.74198322
```
