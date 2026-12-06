# Reconstructed precision-recall curve from a binormal ROC at a prevalence

PR curve implied by an equal-variance binormal ROC (separation `mu`) at
prevalence `pi`. The point-level analogue of
[`ap_binormal`](https://sagesteppe.github.io/lsed/reference/ap_binormal.md)
and the summary-metric counterpart of
[`pr_curve_exact`](https://sagesteppe.github.io/lsed/reference/pr_curve_exact.md).

## Usage

``` r
pr_curve_binormal(mu, pi, grid = 400)
```

## Arguments

- mu:

  Binormal separation (\>= 0).

- pi:

  Prevalence in (0, 1).

- grid:

  Number of recall points on the curve.

## Value

`data.frame` with columns `recall` and `precision`.

## Examples

``` r
head(pr_curve_binormal(mu = 1.5, pi = 0.05))
#>        recall precision
#> 1 0.001000000 0.9596362
#> 2 0.003501253 0.9315522
#> 3 0.006002506 0.9130016
#> 4 0.008503759 0.8979939
#> 5 0.011005013 0.8850002
#> 6 0.013506266 0.8733520
```
