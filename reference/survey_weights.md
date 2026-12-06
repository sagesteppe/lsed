# Inverse-frequency species weights, corrected for domain clipping

Inverse-frequency species weights, corrected for domain clipping

## Usage

``` r
survey_weights(
  coords,
  species,
  domain = NULL,
  min_records = 5,
  p = 0.95,
  damp = 1
)
```

## Arguments

- coords:

  Two-column matrix/data.frame of record coordinates (x, y) in the
  domain's planar CRS (metres).

- species:

  Vector of species labels, one per record (length `nrow(coords)`).

- domain:

  The study domain as an sf polygon or a terra
  `SpatVector`/`SpatExtent`. `NULL` skips the correction (\\\varphi_j
  \equiv 1\\).

- min_records:

  Minimum records a species needs to be included (default `5`). Taxa
  below the floor are dropped entirely, not merely down-weighted. They
  have too few collections to carry a reliable range box or effort
  signal.

- p:

  Inner mass kept by the robust bounding box, as a central probability
  (default `0.95`). The box spans the `(1-p)/2` and `1-(1-p)/2`
  quantiles of x and y, which trims outlier records.

- damp:

  Power applied to the raw weight \\\varphi_j/n_j\\ (default `1`). A
  value of `0.5` softens the down-weighting of common taxa, and `0`
  makes every species equal.

## Value

A `data.frame` with one row per species, for species clearing
`min_records`. Its columns are `species`, `n` (records), `phi`
(\\\varphi_j\\), `freq` (\\f_j = n_j/\varphi_j\\) and `w` (the weight).
Row order follows `sort(unique(species))`.

## See also

[`survey_field`](https://sagesteppe.github.io/lsed/reference/survey_field.md)

## Examples

``` r
set.seed(1)
n <- 60
coords <- cbind(x = runif(n, 0, 2000), y = runif(n, 0, 2000))
species <- rep(c("sp_a", "sp_b"), each = n / 2)
survey_weights(coords, species) # per-species inverse-frequency weights
#>   species  n phi freq          w
#> 1    sp_a 30   1   30 0.03333333
#> 2    sp_b 30   1   30 0.03333333
```
