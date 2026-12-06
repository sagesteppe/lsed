# Correct a scalar PR-AUC from its design prevalence to a target prevalence

Given a reported PR-AUC (\`scalar\`) measured at design prevalence
`pi0`, this recovers the equal-variance binormal ROC that reproduces it
([`ap_binormal`](https://sagesteppe.github.io/lsed/reference/ap_binormal.md)).
It then re-integrates precision at `pi_target`. Use it when only a
summary PR-AUC and the prevalence it was measured at are available.

## Usage

``` r
ap_scalar_to_prev(pr_auc, pi0, pi_target, grid = 20000)
```

## Arguments

- pr_auc:

  Reported PR-AUC (average precision) at the design prevalence.

- pi0:

  Design/evaluation prevalence the `pr_auc` was measured at.

- pi_target:

  Target landscape prevalence to re-price to.

- grid:

  Number of recall points passed to
  [`ap_binormal`](https://sagesteppe.github.io/lsed/reference/ap_binormal.md).

## Value

List with `ap_target` (PR-AUC at `pi_target`), the fitted `mu`, and the
`implied_roc_auc` = `pnorm(mu / sqrt(2))`.

## Examples

``` r
# re-price a reported PR-AUC of 0.60 (measured at 40% prevalence) to 5%
ap_scalar_to_prev(pr_auc = 0.60, pi0 = 0.40, pi_target = 0.05)
#> $ap_target
#> [1] 0.1183961
#> 
#> $mu
#> [1] 0.736845
#> 
#> $implied_roc_auc
#> [1] 0.6988264
#> 
```
