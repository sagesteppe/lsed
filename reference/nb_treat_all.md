# Net benefit of the treat-all reference strategy

The decision-curve reference that acts on every unit. It is
`pi - (1 - pi) * (pt / (1 - pt))`. Treat-none is identically 0.

## Usage

``` r
nb_treat_all(pi, pt)
```

## Arguments

- pi:

  Prevalence in (0, 1).

- pt:

  Numeric vector of threshold probabilities.

## Value

Numeric vector of net benefit, one per element of `pt`.

## Examples

``` r
nb_treat_all(pi = 0.05, pt = c(0.02, 0.05, 0.1, 0.2))
#> [1]  0.03061224  0.00000000 -0.05555556 -0.18750000
```
