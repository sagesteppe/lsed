# Fetch target-group occurrence records from GBIF for the survey-intensity term

Pulls occurrences inside a bounding box from GBIF as sf points, ready to
feed
[`survey_surface`](https://sagesteppe.github.io/lsed/reference/survey_surface.md)
as the target-group records for **S**. The pull uses GBIF's server-side
**bulk download**
([`rgbif::occ_download`](https://docs.ropensci.org/rgbif/reference/occ_download.html)).
This is one prepared job rather than thousands of fragile paged
requests, and it is the route GBIF asks heavy users to take. Use
`count_only = TRUE` first (no account needed) to see the filtered total
before committing.

## Usage

``` r
gbif_records(
  bbox,
  taxon_key = 7707728,
  basis = c("PRESERVED_SPECIMEN", "HUMAN_OBSERVATION"),
  year_from = 1990,
  coord_uncertainty_max = NA,
  crs = NULL,
  count_only = FALSE,
  path = NULL,
  download_dir = NULL,
  user = Sys.getenv("GBIF_USER"),
  pwd = Sys.getenv("GBIF_PWD"),
  email = Sys.getenv("GBIF_EMAIL"),
  poll = 30
)
```

## Arguments

- bbox:

  The area, as an sf/terra object (extent used) or numeric
  `c(xmin, ymin, xmax, ymax)` in lon/lat.

- taxon_key:

  GBIF backbone key to restrict to (default `7707728`, Tracheophyta /
  vascular plants).

- basis:

  `basisOfRecord` values to keep (default preserved specimens + human
  observations).

- year_from:

  Earliest year to keep (default `1990`). `NA` disables.

- coord_uncertainty_max:

  Max coordinate uncertainty in metres (default `NA`, which is off,
  since the field is rarely populated). A number also drops records
  lacking the field.

- crs:

  Output CRS (default lon/lat).

- count_only:

  If `TRUE`, return just the filtered record count. This is a cheap
  request with no account and no download.

- path:

  GeoPackage to write the records to (`NULL` -\> `gbif_records.gpkg` in
  the working directory).

- download_dir:

  Where to save the GBIF download zip (`NULL` -\> beside `path`). It is
  kept so the costly job need not be re-run.

- user, pwd, email:

  GBIF credentials (default the `GBIF_USER`/`GBIF_PWD`/ `GBIF_EMAIL`
  environment variables).

- poll:

  Seconds between status checks while the download is prepared (default
  `30`).

## Value

With `count_only`, an integer. Otherwise an sf of `POINT`s with
`speciesKey`, `species`, `basisOfRecord`,
`coordinateUncertaintyInMeters` and `year`. The attributes are `path`
(file written) and `doi` (citable download). Pass its coords and
`speciesKey` to
[`survey_surface`](https://sagesteppe.github.io/lsed/reference/survey_surface.md).

## Details

**Requires a free GBIF account** for the download (not for the count).
Register at <https://www.gbif.org/>, then set `GBIF_USER`, `GBIF_PWD`
and `GBIF_EMAIL` (e.g. in `~/.Renviron`) or pass them as arguments. A
download is minted under your account and citable by its DOI.

**Filtering is the point.** A raw vascular-plant pull is swamped by
imprecise iNaturalist observations. `year_from` and
`coord_uncertainty_max` trim to records fit to mark *where a careful
collection happened*. The uncertainty filter also drops records with
*no* uncertainty recorded, which is most of them. It therefore defaults
to `NA` (off). Set e.g. `100` only if you want to keep solely
well-located records.

## See also

[`survey_surface`](https://sagesteppe.github.io/lsed/reference/survey_surface.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# lon/lat bounding box (xmin, ymin, xmax, ymax) over the Colorado Front Range
bb <- c(-105.6, 39.0, -105.4, 39.2)

# cheap preview: filtered record count, no GBIF account needed
gbif_records(bb, count_only = TRUE)

# full pull (needs GBIF_USER / GBIF_PWD / GBIF_EMAIL) to an sf of points
recs <- gbif_records(bb, year_from = 2000, crs = 32613)
} # }
```
