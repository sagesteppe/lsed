# Cox calibration intercept and slope on evaluation set predictions

Cox (logistic) calibration of predicted probabilities against observed
outcomes (Cox 1958). The **slope** comes from
`glm(truth ~ logit(prob))`: 1 for well-spread predictions, \< 1 if the
model is over-confident (probabilities too close to 0 / 1 for how well
it discriminates), \> 1 if under-confident. The **intercept**
("calibration-in-the-large") comes from the same model with the logit
held fixed as an offset (slope forced to 1): 0 when predictions are
right on average, negative when the model over-predicts presence,
positive when it under-predicts.

## Usage

``` r
cox_calibration(truth, prob, weights = NULL, se = FALSE, max_coef = 15)
```

## Arguments

- truth:

  Outcomes coded 1 / 0 (numeric, or a factor with levels `"0"` and
  `"1"`).

- prob:

  Predicted probabilities. Clamped with
  [`clamp`](https://sagesteppe.github.io/lsed/reference/clamp.md) so the
  logits stay finite.

- weights:

  Optional case weights, e.g. from
  [`reweight`](https://sagesteppe.github.io/lsed/reference/reweight.md)
  to score the predictions at a target prevalence. `NULL` (default)
  gives every point weight 1. With weights both fits are weighted and
  the standard errors are sandwich (HC0) errors, because model-based
  errors would treat the weights as replicate counts.

- se:

  Logical. If `TRUE`, also return the standard errors.

- max_coef:

  Separation guard. A slope fit that did not converge or has any
  \|coefficient\| \>= `max_coef`, or an intercept with \|value\| \>=
  `max_coef`, is returned as `NA`. `Inf` turns the guard off and always
  returns the estimate.

## Value

Named numeric vector `c(cox_intercept, cox_slope)`; with `se = TRUE`,
also `cox_intercept_se` and `cox_slope_se`. Any entry may be `NA_real_`.

## Details

The intercept is solved directly from its score equation,
`sum(w * (truth - plogis(a + logit(prob)))) = 0`, which is monotone in
`a` with a single root. `glm(truth ~ 1, offset = logit(prob))` can
diverge under near-separation while still reporting convergence.

## References

Cox, D. R. (1958). Two further applications of a model for binary
regression. *Biometrika* 45, 562–565.

## Examples

``` r
truth <- c(1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0)
prob  <- c(0.62, 0.30, 0.55, 0.52, 0.22, 0.78, 0.45, 0.48, 0.18, 0.58,
0.71, 0.35, 0.40, 0.12, 0.49, 0.66, 0.28, 0.15)
cox_calibration(truth, prob)
#> cox_intercept     cox_slope 
#>    -0.2262676     3.0866973 
# with standard errors, scored as if presences were 5% of the landscape
cox_calibration(truth, prob, weights = reweight(truth, 0.05), se = TRUE)
#>    cox_intercept        cox_slope cox_intercept_se     cox_slope_se 
#>       -2.4711602        4.2405732        0.4941346        1.8538524 
```
