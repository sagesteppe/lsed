# Lower bound on predicted suitability from its standard error

Build a one-sided lower confidence bound on a suitability surface, cell
by cell, from the prediction and its standard error (SE). Ranking on the
bound instead of the prediction penalises uncertainty: of two cells with
the same predicted suitability, the one the model is less sure of scores
lower. Pass the result to
[`rank_calculate`](https://sagesteppe.github.io/lsed/reference/rank_calculate.md)
(`lower`) to use it as the suitability term **P**.

## Usage

``` r
suitability_lower(
  suitability,
  se,
  level = 0.8,
  scale = c("response", "link"),
  transform = NULL
)
```

## Arguments

- suitability:

  `SpatRaster` (or path) of the prediction, on the scale `se` belongs to
  (see Details).

- se:

  `SpatRaster` (or path) of its SE, on the same grid.

- level:

  One-sided confidence of the bound, in \\\[0.5, 1)\\. The bound is the
  `1 - level` quantile: `0.8` gives the 20th percentile. Higher is more
  cautious.

- scale:

  `"response"` (default) or `"link"`.

- transform:

  Optional non-decreasing function applied to the prediction and the
  bound, e.g. a calibration. Default: identity on the response scale,
  `plogis` on the link scale.

## Value

A two-layer `SpatRaster`: `estimate`, the transformed prediction, and
`lower`, the transformed bound. A missing SE gives a missing bound; an
SE of 0 gives the prediction. `level` is stored in its metadata
([`terra::metags`](https://rspatial.github.io/terra/reference/metags.html),
kept when written to GeoTIFF).

## Details

The bound is computed per cell, before cells are summarised into units.
Errors in neighbouring cells are strongly correlated, so the mean of the
cell bounds is the conservative summary of a unit; subtracting the SE of
a unit mean computed as if cells were independent would shrink the
penalty with unit size.

**Response scale** (`scale = "response"`). `suitability` is a
probability in \\\[0,1\]\\ and `se` its SE on the same scale (e.g.
`ranger` `predict(type = "se")`, or the SD of bootstrap or ensemble
predictions). Each cell is given a Beta distribution with the prediction
as its mean and the SE as its SD (method of moments), and the bound is
its `1 - level` quantile. The Beta is bounded at 0 and skewed near it,
so no cap is needed. Where the SE is too large for any Beta with that
mean (\\SE^2 \ge \mu(1 - \mu)\\) the limiting Bernoulli is used: the
bound is 0 if \\\mu \< level\\, else 1.

**Link scale** (`scale = "link"`). `suitability` is a linear predictor
and `se` its SE on that scale (e.g. a GLM or GAM
`predict(type = "link", se.fit = TRUE)`). The bound is \\\eta -
z\_{level} SE\\, a normal quantile on the link scale.

**Calibrated surfaces.** A calibration (Platt, isotonic, prevalence
shift) changes the scale of the prediction but not of its SE. Do not
pair a calibrated surface with an uncalibrated SE. Instead give the
uncalibrated prediction and SE here and the calibration as `transform`:
the bound is taken on the scale the SE belongs to and then mapped
through `transform`. Because `transform` must be non-decreasing,
quantiles carry through it unchanged, so `level` keeps its meaning. On
the link scale `transform` is the inverse link (default `plogis`).

**Checks.** Errors: grids that differ; a `transform` that is not
non-decreasing, not finite, or leaves \\\[0,1\]\\; on the response
scale, values outside \\\[0,1\]\\ or an SE above 0.5 (the largest SD any
\\\[0,1\]\\ variable can have). Warning: more than 1% of cells with
\\0.05 \le \mu \le 0.95\\ have an SE no Beta can hold, the usual sign of
an SE on another scale (e.g. logit). Message: cells with a predicted
suitability of about 0 (at most 1e-5) but a positive SE, which suggests
the SE and the prediction come from different models. Checks run on up
to `1e5` regularly sampled cells. They catch gross mismatches only: an
SE from a sibling model on the right scale passes them all.
[`rank_calculate`](https://sagesteppe.github.io/lsed/reference/rank_calculate.md)
adds one more: the `estimate` layer must reproduce its `suitability`.

`level` is nominal. An SE usually reflects only part of the uncertainty
(e.g. a forest's resampling variability, not model-structure error or
the calibration's own fit), and a calibration changes the size of the
penalty relative to the spread of the prediction. Compare levels within
one surface, not across models.

## See also

[`rank_calculate`](https://sagesteppe.github.io/lsed/reference/rank_calculate.md)

## Examples

``` r
# A small surface: an uncalibrated vote fraction and its SE
mu <- terra::rast(nrows = 20, ncols = 20, xmin = 0, xmax = 20, ymin = 0,
  ymax = 20, vals = seq(0.01, 0.95, length.out = 400))
se <- mu * 0 + 0.05

# 1. Uncalibrated prediction, SE on the same scale
lo <- suitability_lower(mu, se, level = 0.8)
lo
#> class       : SpatRaster
#> size        : 20, 20, 2  (nrow, ncol, nlyr)
#> resolution  : 1, 1  (x, y)
#> extent      : 0, 20, 0, 20  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat WGS 84 (CRS84) (OGC:CRS84)
#> source(s)   : memory
#> names       : estimate,    lower
#> min values  :     0.01,        0
#> max values  :     0.95, 0.917933

# 2. Platt-calibrated prediction: give the raw prediction and SE, and the
# calibration as `transform`. rank_calculate() then checks that the
# `estimate` layer matches the calibrated surface it ranks on.
platt <- function(p) plogis(-0.05 + 0.69 * qlogis(clamp(p)))
lo_cal <- suitability_lower(mu, se, level = 0.8, transform = platt)

# 3. A GLM or GAM linear predictor and its link-scale SE
eta <- log(mu / (1 - mu))
se_link <- se / (mu * (1 - mu))
lo_link <- suitability_lower(eta, se_link, level = 0.8, scale = "link")

# Mismatches the checks catch
# a link-scale SE passed as a response-scale one
try(suitability_lower(mu, se_link))
#> Error in .se_guard(mu, se, level, scale, transform) : 
#>   `se` exceeds 0.5, the largest SD a [0, 1] variable can have. Is it on the link scale (use scale = "link") or a variance?
# a percent-scale prediction
try(suitability_lower(mu * 100, se))
#> Error in .se_guard(mu, se, level, scale, transform) : 
#>   `suitability` has values outside [0, 1]. Is it a probability? For a linear predictor use scale = "link".
# a transform that reverses the order of cells
try(suitability_lower(mu, se, transform = function(p) 1 - p))
#> Error in .se_guard(mu, se, level, scale, transform) : 
#>   `transform` must be non-decreasing, or quantiles do not carry through it
# an SE too large for the prediction in many cells (warning)
lo_wide <- suitability_lower(mu, mu * 0 + 0.3)
#> Warning: 11.5% of cells with suitability in [0.05, 0.95] have an SE no distribution on [0, 1] can have; is `se` on another scale?
# a positive SE where the prediction is 0 (message)
mu0 <- terra::ifel(mu < 0.05, 0, mu)
lo_floor <- suitability_lower(mu0, se)
#> 4.2% of cells have suitability of about 0 (at most 1e-5) but a positive SE; the SE may come from a different model than the prediction. Their bound is about 0.
```
