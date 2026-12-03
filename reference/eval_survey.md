# Evaluate the field at arbitrary locations

Computes \\S(x)\\ at any set of query points, which is the whole point
of keeping the model gridless. Records are indexed into a
`trunc`\\\sigma\\ bucket grid. Each query is summed only against records
in its own and the eight neighbouring buckets. Cost is therefore local
(\\\propto\\ records within support) regardless of how widely the
queries are scattered. It is not the query count times the record count.

## Usage

``` r
eval_survey(field, xy, species = NULL, chunk = 2048L)
```

## Arguments

- field:

  A `survey_field`.

- xy:

  Two-column matrix/data.frame of query coordinates (same CRS as the
  records).

- species:

  Optional subset of species labels. Restricts the sum to those taxa
  (recovers a single additive layer, or any partial sum).

- chunk:

  Unused, kept for backward compatibility.

## Value

Numeric vector of \\S\\ values, length `nrow(xy)`.
