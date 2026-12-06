# Cox calibration intercept and slope on evaluation set predictions

Cox (logistic) calibration of predicted probabilities against observed
outcomes. The slope comes from `glm(truth ~ logit(prob))`. The intercept
("calibration-in-the-large") comes from
`glm(truth ~ 1, offset = logit(prob))`. Separated or non-converging fits
(\|coef\| \>= 15) are dropped to `NA`.

## Usage

``` r
cox_calibration(truth, prob)
```

## Arguments

- truth:

  Outcomes coded 1 / 0.

- prob:

  Predicted probabilities.

## Value

Named numeric vector `c(cox_intercept, cox_slope)`. Either entry may be
`NA_real_`.

## Examples

``` r
truth <- c(1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0)
prob  <- c(0.62, 0.30, 0.55, 0.52, 0.22, 0.78, 0.45, 0.48, 0.18, 0.58,
           0.71, 0.35, 0.40, 0.12, 0.49, 0.66, 0.28, 0.15)
cox_calibration(truth, prob)
#> cox_intercept     cox_slope 
#>    -0.2262676     3.0866973 
```
