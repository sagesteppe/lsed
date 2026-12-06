# Recalibrate predicted probabilities to a target prevalence (logit shift)

Shift predictions on the logit scale from their observed prevalence
`p_obs` to a target prevalence `pi`, leaving relative ordering intact.
The shift is `plogis(logit(prob) - logit(p_obs) + logit(pi))`. Inputs
are clamped with
[`clamp`](https://sagesteppe.github.io/lsed/reference/clamp.md) to keep
the logits finite.

## Usage

``` r
recalibrate_to_prevalence(prob, p_obs, pi)
```

## Arguments

- prob:

  Predicted probabilities.

- p_obs:

  Prevalence the predictions were produced at.

- pi:

  Target landscape prevalence in (0, 1).

## Value

Numeric vector of recalibrated probabilities.

## Examples

``` r
prob <- c(0.2, 0.4, 0.6, 0.8)
# shift predictions made at 40% prevalence down to a 5% landscape prevalence
recalibrate_to_prevalence(prob, p_obs = 0.4, pi = 0.05)
#> [1] 0.01935484 0.05000000 0.10588235 0.24000000
```
