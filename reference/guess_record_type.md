# Guess record type from a dataset / origin column

Flags records that come from structured **vegetation-plot** programmes.
In these every species present is catalogued, so the record stands for a
complete local survey. Flagging works by pattern-matching a free-text
dataset, institution or origin field. It is a convenience for when the
user has not labelled `record_type` by hand. Always eyeball the result,
since origin strings are inconsistent.

## Usage

``` r
guess_record_type(
  origin,
  plot_patterns = c("vegbank", "\\bFIA\\b", "\\bAIM\\b", "\\bNEON\\b",
    "\\bCVS\\b", "carolina veg", "\\bNPS\\b", "rel[eé]v[eé]", "quadrat",
    "\\bplot\\b", "inventory"),
  plot_label = "Plot",
  other_label = "Opportunistic"
)
```

## Arguments

- origin:

  Character (or factor) vector of dataset/origin labels, one per record.

- plot_patterns:

  Case-insensitive regular expressions marking plot programmes. The
  defaults cover FIA, AIM, VegBank, NEON, the Carolina Vegetation
  Survey, NPS I&M, and generic plot/releve/quadrat/inventory wording.
  Override or extend as needed.

- plot_label, other_label:

  Labels returned for matches and non-matches (defaults `"Plot"` /
  `"Opportunistic"`). `NA` origins return `NA`.

## Value

A character vector the length of `origin`, suitable to pass as
`record_type`.

## Details

PLEASE NOTE - this is tailored for use in the United States. Users from
other regions are kindly asked to submit new matches for their regions,
they will be readily approved in PR's or by comments on GitHub.

## See also

[`survey_surface`](https://sagesteppe.github.io/lsed/reference/survey_surface.md),
[`survey_field`](https://sagesteppe.github.io/lsed/reference/survey_field.md)

## Examples

``` r
origin <- c(
  "FIA plot network", "iNaturalist casual grade",
  "NEON vegetation structure", "herbarium specimen", NA
)
guess_record_type(origin) # "Plot" / "Opportunistic" (NA stays NA)
#> [1] "Plot"          "Opportunistic" "Plot"          "Opportunistic"
#> [5] NA             
```
