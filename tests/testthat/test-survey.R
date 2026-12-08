skip_if_not_installed("terra")
skip_if_not_installed("sf")

test_that("survey_weights drops sub-floor taxa and keeps w in (0, 1]", {
  set.seed(1)
  coords <- rbind(
    # A: 20 records
    cbind(runif(20, 0, 1000), runif(20, 0, 1000)),
    cbind(runif(3, 0, 1000), runif(3, 0, 1000))
    # B: 3 records
  )
  species <- c(rep("A", 20), rep("B", 3))
  w <- survey_weights(coords, species, min_records = 5)
  # B is below the floor, dropped
  expect_equal(w$species, "A")
  expect_true(all(w$w > 0 & w$w <= 1))
  expect_equal(w$n, 20)
})

test_that("guess_record_type flags plot programmes", {
  gt <- guess_record_type(c("FIA plots", "iNaturalist", "NEON veg survey", NA))
  expect_equal(gt, c("Plot", "Opportunistic", "Plot", NA))
})

test_that("eval_survey is high near records, zero beyond kernel support", {
  set.seed(1)
  # 6 records clustered at origin
  coords <- cbind(rnorm(6, 0, 10), rnorm(6, 0, 10))
  fld <- survey_field(coords, rep("A", 6), sigma = 50, min_records = 5)
  expect_s3_class(fld, "survey_field")
  s_near <- eval_survey(fld, matrix(c(0, 0), ncol = 2))
  s_far <- eval_survey(fld, matrix(c(1e5, 1e5), ncol = 2))
  expect_gt(s_near, 0)
  expect_equal(s_far, 0)
  # restricting to an absent species recovers the empty (zero) layer
  expect_equal(eval_survey(fld, matrix(c(0, 0), ncol = 2), species = "Z"), 0)
})

test_that("survey_surface renders a [0,1] sparsity view end to end", {
  set.seed(1)
  coords <- cbind(rnorm(6, 500, 10), rnorm(6, 500, 10))
  tmpl <- terra::rast(
    terra::ext(0, 1000, 0, 1000),
    resolution = 50,
    crs = "EPSG:3857"
  )
  srf <- survey_surface(
    coords,
    rep("A", 6),
    template = tmpl,
    sigma = 50,
    min_records = 5,
    invert = TRUE
  )
  expect_s4_class(srf, "SpatRaster")
  expect_gte(terra::global(srf, "min", na.rm = TRUE)[[1]], 0)
  expect_lte(terra::global(srf, "max", na.rm = TRUE)[[1]], 1)
})

test_that("survey_raster: raw view is field; rescale/invert give sparsity", {
  set.seed(1)
  # records clustered at (500, 500)
  coords <- cbind(rnorm(6, 500, 10), rnorm(6, 500, 10))
  fld <- survey_field(coords, rep("A", 6), sigma = 50, min_records = 5)
  tmpl <- terra::rast(
    terra::ext(0, 1000, 0, 1000),
    resolution = 50,
    crs = "EPSG:3857"
  )

  # rescale = "none": the raw intensity field, non-negative, peaking at the
  # records
  raw <- survey_raster(fld, template = tmpl, rescale = "none")
  expect_s4_class(raw, "SpatRaster")
  expect_equal(names(raw), "S")
  expect_gte(terra::global(raw, "min", na.rm = TRUE)[[1]], 0)
  expect_gt(
    # hotspot
    terra::extract(raw, matrix(c(500, 500), ncol = 2))[[1]],
    terra::extract(raw, matrix(c(50, 50), ncol = 2))[[1]]
    # empty corner
  )

  # quantile-rescaled + inverted: the [0,1] sparsity surface the index consumes,
  # LOW where the ground is well surveyed
  spars <- survey_raster(
    fld,
    template = tmpl,
    rescale = "quantile",
    invert = TRUE
  )
  expect_gte(terra::global(spars, "min", na.rm = TRUE)[[1]], 0)
  expect_lte(terra::global(spars, "max", na.rm = TRUE)[[1]], 1)
  expect_lt(
    # surveyed -> low
    terra::extract(spars, matrix(c(500, 500), ncol = 2))[[1]],
    terra::extract(spars, matrix(c(50, 50), ncol = 2))[[1]]
    # unsurveyed -> high
  )
})

test_that("survey_raster builds from an extent and guards its arguments", {
  set.seed(1)
  coords <- cbind(rnorm(6, 500, 10), rnorm(6, 500, 10))
  fld <- survey_field(coords, rep("A", 6), sigma = 50, min_records = 5)
  ext <- terra::ext(0, 1000, 0, 1000)

  # an extent + res is an alternative to a template raster; two res = two views
  # of one model
  expect_equal(
    terra::res(survey_raster(fld, template = ext, res = 100, rescale = "none"))[
      1
    ],
    100
  )
  expect_equal(
    terra::res(survey_raster(fld, template = ext, res = 50, rescale = "none"))[
      1
    ],
    50
  )

  # extent needs res
  expect_error(survey_raster(fld, template = ext), "res")
  expect_error(
    survey_raster(
      fld,
      template = ext,
      # no complement of an
      res = 50,
      rescale = "none",
      invert = TRUE
    ),
    "invert"
    # unbounded field
  )
})

test_that("plot records are deduplicated, weighted, kept out of counts", {
  set.seed(1)
  opp <- cbind(runif(10, 0, 1000), runif(10, 0, 1000))
  # one plot catalogued 3 species (3 rows at one spot), another 1 species
  plots <- rbind(c(200, 200), c(200, 200), c(200, 200), c(800, 800))
  coords <- rbind(opp, plots)
  species <- c(rep("A", 10), "A", "B", "C", "A")
  # plot_types are matched case-insensitively
  rtype <- c(rep("Opportunistic", 10), rep("plot", 4))
  fld <- survey_field(coords, species, record_type = rtype, plot_weight = 2)
  is_plot <- fld$species == "__plot__"
  # two plot locations survive, each at plot_weight
  expect_equal(sum(is_plot), 2)
  expect_equal(fld$coords[is_plot, , drop = FALSE],
               plots[c(1, 4), ], ignore_attr = TRUE)
  expect_equal(fld$w[is_plot], c(2, 2))
  # the opportunistic weights count only the 10 opportunistic A records
  expect_equal(fld$weights$n, 10)
  expect_equal(fld$w[!is_plot], rep(fld$weights$w, 10))
  # record_type must have one label per record
  expect_error(survey_field(coords, species, record_type = rtype[-1]))
})

test_that("survey_surface guesses record types from origin", {
  set.seed(1)
  coords <- cbind(runif(8, 0, 1000), runif(8, 0, 1000))
  species <- rep("A", 8)
  origin <- c(rep("iNaturalist", 6), "FIA plots", "FIA plots")
  tmpl <- terra::rast(terra::ext(0, 1000, 0, 1000), resolution = 100,
                      crs = "EPSG:3857")
  guessed <- survey_surface(coords, species, template = tmpl, sigma = 100,
                            origin = origin, rescale = "none")
  given <- survey_surface(coords, species, template = tmpl, sigma = 100,
                          record_type = guess_record_type(origin),
                          rescale = "none")
  plain <- survey_surface(coords, species, template = tmpl, sigma = 100,
                          rescale = "none")
  expect_equal(terra::values(guessed), terra::values(given))
  expect_false(isTRUE(all.equal(terra::values(guessed),
                                terra::values(plain))))
})

test_that("weights may be a named vector; unnamed species are dropped", {
  coords <- cbind(c(0, 10, 20, 500, 510), c(0, 10, 20, 500, 510))
  species <- c("A", "A", "A", "B", "B")
  fld <- survey_field(coords, species, weights = c(A = 0.25))
  expect_equal(fld$species, rep("A", 3))
  expect_equal(fld$w, rep(0.25, 3))
  # only a vector was given, so no weights table is kept
  expect_null(fld$weights)
  # if no record survives, that is an error
  expect_error(
    survey_field(coords, species, weights = c(Z = 1)),
    "no records remain"
  )
})

test_that("survey_weights errors when no species clears the floor", {
  coords <- cbind(1:3, 1:3)
  expect_error(
    survey_weights(coords, c("A", "A", "B"), min_records = 5),
    "no species clears"
  )
})

test_that("survey_raster: rescale = 'max' peaks at 1; keeps vector CRS", {
  set.seed(1)
  coords <- cbind(rnorm(6, 500, 10), rnorm(6, 500, 10))
  fld <- survey_field(coords, rep("A", 6), sigma = 50, min_records = 5)
  v <- terra::vect(terra::ext(0, 1000, 0, 1000), crs = "EPSG:3857")
  r <- survey_raster(fld, template = v, res = 100, rescale = "max")
  expect_equal(terra::global(r, "max", na.rm = TRUE)[[1]], 1)
  expect_true(terra::same.crs(r, v))
})

test_that("survey_weights takes an sf domain and rejects other types", {
  set.seed(1)
  coords <- cbind(runif(10, 0, 1000), runif(10, 0, 1000))
  dom <- sf::st_sf(geometry = sf::st_as_sfc(sf::st_bbox(
    c(xmin = 0, ymin = 0, xmax = 500, ymax = 1000),
    crs = sf::st_crs(3857)
  )))
  w <- survey_weights(coords, rep("A", 10), domain = dom)
  # half the records' box lies outside the domain, so phi < 1
  expect_lt(w$phi, 1)
  expect_gt(w$phi, 0)
  expect_error(
    survey_weights(coords, rep("A", 10), domain = "everywhere"),
    "domain must be"
  )
})
