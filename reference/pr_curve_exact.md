# Exact precision-recall curve at a target prevalence

Full PR curve from point-level predictions, case-weighted to prevalence
`pi` with
[`reweight`](https://sagesteppe.github.io/lsed/reference/reweight.md).
The point-level analogue of
[`ap_pointwise`](https://sagesteppe.github.io/lsed/reference/ap_pointwise.md)
(which integrates this curve).

## Usage

``` r
pr_curve_exact(truth, prob, pi)
```

## Arguments

- truth:

  Outcomes coded 1 / 0.

- prob:

  Predicted probabilities/scores.

- pi:

  Target prevalence in (0, 1).

## Value

`data.frame` with columns `recall` and `precision`, ordered by
descending score.

## Examples

``` r
truth <- c(1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0)
prob  <- c(0.62, 0.30, 0.55, 0.52, 0.22, 0.78, 0.45, 0.48, 0.18, 0.58,
           0.71, 0.35, 0.40, 0.12, 0.49, 0.66, 0.28, 0.15)
head(pr_curve_exact(truth, prob, pi = 0.05))
#>      recall precision
#> 1 0.1428571 1.0000000
#> 2 0.2857143 1.0000000
#> 3 0.4285714 1.0000000
#> 4 0.5714286 1.0000000
#> 5 0.5714286 0.2485876
#> 6 0.7142857 0.2925532
```
