# Exact per-point average precision (PR-AUC) at a target prevalence

Average precision computed directly from predictions on evaluation data,
case-weighted to a target landscape prevalence with
[`reweight`](https://sagesteppe.github.io/lsed/reference/reweight.md).
While recall is prevalence-invariant, precision is not. Here the weights
re-price the PR curve. This is the exact route, used whenever the
evaluation set is available.

## Usage

``` r
ap_pointwise(truth, prob, pi)
```

## Arguments

- truth:

  Outcomes coded 1 (presence) / 0 (absence).

- prob:

  Predicted probabilities (or any score), same length as `truth`.

- pi:

  Target landscape prevalence in (0, 1).

## Value

Scalar average precision, or `NA_real_` if a class is absent.

## See also

[`ap_binormal`](https://sagesteppe.github.io/lsed/reference/ap_binormal.md)
for the summary-metric counterpart.

## Examples

``` r
truth <- c(1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0)
prob  <- c(0.62, 0.30, 0.55, 0.52, 0.22, 0.78, 0.45, 0.48, 0.18, 0.58,
           0.71, 0.35, 0.40, 0.12, 0.49, 0.66, 0.28, 0.15)
# average precision re-priced to a 5% landscape prevalence
ap_pointwise(truth, prob, pi = 0.05)
#> [1] 0.6515608
```
