skip_if_not_installed("terra")

mk_rast <- function(vals) {
  terra::rast(
    nrows = 10, ncols = 10, xmin = 0, xmax = 10, ymin = 0, ymax = 10,
    vals = vals
  )
}
mu_vals <- seq(0.02, 0.9, length.out = 100)

test_that(".beta_lower matches qbeta; handles SE 0, NA, Bernoulli limit", {
  mu <- c(0.2, 0.5, 0.3, 0.3, 0.001, 0.95, NA)
  sd <- c(0.05, 0.1, 0, NA, 0.05, 0.5, 0.1)
  lo <- lsed:::.beta_lower(mu, sd, 0.2)
  nu <- mu * (1 - mu) / sd^2 - 1
  expect_equal(lo[1:2], qbeta(0.2, mu[1:2] * nu[1:2], (1 - mu[1:2]) * nu[1:2]))
  # SE 0 returns the mean; NA SE is left as the mean here (the caller sets NA)
  expect_equal(lo[3], 0.3)
  # no Beta fits: Bernoulli(mu) quantile, 0 below the level and 1 above it
  expect_equal(lo[5], 0)
  expect_equal(lo[6], 1)
  expect_true(is.na(lo[7]))
})

test_that("response-scale bound is the Beta quantile and falls with level", {
  mu <- mk_rast(mu_vals)
  se <- mk_rast(rep(0.05, 100))
  lo8 <- suitability_lower(mu, se, level = 0.8)
  expect_equal(names(lo8), c("estimate", "lower"))
  expect_equal(terra::values(lo8$estimate, mat = FALSE), mu_vals)
  nu <- mu_vals * (1 - mu_vals) / 0.05^2 - 1
  ref <- ifelse(
    nu > 0,
    qbeta(0.2, pmax(mu_vals * nu, 1e-9), pmax((1 - mu_vals) * nu, 1e-9)),
    as.numeric(0.2 >= 1 - mu_vals)
  )
  expect_equal(terra::values(lo8$lower, mat = FALSE), ref)
  lo95 <- suitability_lower(mu, se, level = 0.95)
  v8 <- terra::values(lo8$lower, mat = FALSE)
  v95 <- terra::values(lo95$lower, mat = FALSE)
  expect_true(all(v95 <= v8) && all(v8 <= mu_vals))
  # level travels in the metadata
  mt <- terra::metags(lo8)
  expect_equal(mt$value[mt$name == "lsed_level"], "0.8")
})

test_that("SE 0 gives the prediction; a missing SE gives a missing bound", {
  se_vals <- rep(0.05, 100)
  se_vals[1] <- 0
  se_vals[2] <- NA
  lo <- suitability_lower(mk_rast(mu_vals), mk_rast(se_vals))
  v <- terra::values(lo$lower, mat = FALSE)
  expect_equal(v[1], mu_vals[1])
  expect_true(is.na(v[2]))
})

test_that("transform is applied to both layers after the bound", {
  platt <- function(p) plogis(-0.05 + 0.69 * qlogis(clamp(p)))
  mu <- mk_rast(mu_vals)
  se <- mk_rast(rep(0.05, 100))
  raw <- suitability_lower(mu, se, level = 0.8)
  cal <- suitability_lower(mu, se, level = 0.8, transform = platt)
  expect_equal(
    terra::values(cal, mat = TRUE),
    platt(terra::values(raw, mat = TRUE)),
    ignore_attr = TRUE
  )
})

test_that("link scale is a normal bound mapped through the inverse link", {
  eta_vals <- qlogis(mu_vals)
  se_vals <- rep(0.4, 100)
  lo <- suitability_lower(
    mk_rast(eta_vals), mk_rast(se_vals), level = 0.9, scale = "link"
  )
  expect_equal(terra::values(lo$estimate, mat = FALSE), mu_vals)
  expect_equal(
    terra::values(lo$lower, mat = FALSE),
    plogis(eta_vals - qnorm(0.9) * se_vals)
  )
})

test_that("impossible inputs are errors", {
  mu <- mk_rast(mu_vals)
  se <- mk_rast(rep(0.05, 100))
  expect_error(suitability_lower(mu * 100, se), "outside \\[0, 1\\]")
  expect_error(suitability_lower(mu, se * 20), "exceeds 0.5")
  expect_error(suitability_lower(mu, -se), "negative")
  expect_error(
    suitability_lower(mu, se, transform = function(p) 1 - p),
    "non-decreasing"
  )
  expect_error(
    suitability_lower(mu, se, transform = function(p) p * 2),
    "map into"
  )
  expect_error(suitability_lower(mu, se, level = 0.3), "level")
  expect_error(suitability_lower(mu, se, level = 1), "level")
  other <- terra::rast(
    nrows = 5, ncols = 5, xmin = 0, xmax = 10, ymin = 0, ymax = 10, vals = 0.05
  )
  expect_error(suitability_lower(mu, other), "same grid")
})

test_that("an implausibly large SE warns; SE at a zero prediction messages", {
  mu <- mk_rast(mu_vals)
  expect_warning(
    suitability_lower(mu, mk_rast(rep(0.3, 100))),
    "another scale"
  )
  mu0 <- mu_vals
  mu0[1:5] <- 0
  expect_message(
    suitability_lower(mk_rast(mu0), mk_rast(rep(0.05, 100))),
    "different model"
  )
  # well-behaved inputs are silent
  expect_silent(suitability_lower(mu, mk_rast(rep(0.05, 100))))
})

test_that("paths are read; multi-layer and non-function inputs are errors", {
  mu <- mk_rast(mu_vals)
  se <- mk_rast(rep(0.05, 100))
  f_mu <- withr::local_tempfile(fileext = ".tif")
  f_se <- withr::local_tempfile(fileext = ".tif")
  terra::writeRaster(mu, f_mu)
  terra::writeRaster(se, f_se)
  from_path <- suitability_lower(f_mu, f_se)
  expect_equal(
    terra::values(from_path$lower, mat = FALSE),
    terra::values(suitability_lower(mu, se)$lower, mat = FALSE),
    tolerance = 1e-6
  )
  expect_error(suitability_lower(c(mu, mu), se), "single layer")
  expect_error(suitability_lower(mu, se, transform = "platt"), "a function")
  expect_error(
    suitability_lower(mu, se, transform = function(p) p[1]),
    "one finite value per input"
  )
  expect_error(
    suitability_lower(mk_rast(rep(NA_real_, 100)), se),
    "share no non-missing cells"
  )
})

test_that("the checks sample large rasters and still catch a bad SE", {
  big <- function(v) {
    terra::rast(nrows = 400, ncols = 300, xmin = 0, xmax = 300, ymin = 0,
                ymax = 400, vals = v)
  }
  n <- 400 * 300
  mu <- big(rep(seq(0.1, 0.9, length.out = 300), 400))
  expect_gt(n, 1e5)
  expect_silent(lo <- suitability_lower(mu, big(rep(0.05, n))))
  expect_equal(terra::ncell(lo), n)
  expect_warning(suitability_lower(mu, big(rep(0.45, n))), "another scale")
})
