#' Lower bound on predicted suitability from its standard error
#'
#' Build a one-sided lower confidence bound on a suitability surface, cell by
#' cell, from the prediction and its standard error (SE). Ranking on the bound
#' instead of the prediction penalises uncertainty: of two cells with the same
#' predicted suitability, the one the model is less sure of scores lower. Pass
#' the result to \code{\link{rank_calculate}} (\code{lower}) to use it as the
#' suitability term \strong{P}.
#'
#' The bound is computed per cell, before cells are summarised into units.
#' Errors in neighbouring cells are strongly correlated, so the mean of the cell
#' bounds is the conservative summary of a unit; subtracting the SE of a unit
#' mean computed as if cells were independent would shrink the penalty with
#' unit size.
#'
#' \strong{Response scale} (\code{scale = "response"}). \code{suitability} is a
#' probability in \eqn{[0,1]} and \code{se} its SE on the same scale (e.g.
#' \code{ranger} \code{predict(type = "se")}, or the SD of bootstrap or ensemble
#' predictions). Each cell is given a Beta distribution with the prediction as
#' its mean and the SE as its SD (method of moments), and the bound is its
#' \code{1 - level} quantile. The Beta is bounded at 0 and skewed near it, so no
#' cap is needed. Where the SE is too large for any Beta with that mean
#' (\eqn{SE^2 \ge \mu(1 - \mu)}) the limiting Bernoulli is used: the bound is 0
#' if \eqn{\mu < level}, else 1.
#'
#' \strong{Link scale} (\code{scale = "link"}). \code{suitability} is a linear
#' predictor and \code{se} its SE on that scale (e.g. a GLM or GAM
#' \code{predict(type = "link", se.fit = TRUE)}). The bound is
#' \eqn{\eta - z_{level} SE}, a normal quantile on the link scale.
#'
#' \strong{Calibrated surfaces.} A calibration (Platt, isotonic, prevalence
#' shift) changes the scale of the prediction but not of its SE. Do not pair a
#' calibrated surface with an uncalibrated SE. Instead give the uncalibrated
#' prediction and SE here and the calibration as \code{transform}: the bound is
#' taken on the scale the SE belongs to and then mapped through
#' \code{transform}. Because \code{transform} must be non-decreasing, quantiles
#' carry through it unchanged, so \code{level} keeps its meaning. On the link
#' scale \code{transform} is the inverse link (default \code{plogis}).
#'
#' \strong{Checks.} Errors: grids that differ; a \code{transform} that is not
#' non-decreasing, not finite, or leaves \eqn{[0,1]}; on the response scale,
#' values outside \eqn{[0,1]} or an SE above 0.5 (the largest SD any
#' \eqn{[0,1]} variable can have). Warning: more than 1\% of cells with
#' \eqn{0.05 \le \mu \le 0.95} have an SE no Beta can hold, the usual sign of an
#' SE on another scale (e.g. logit). Message: cells with a predicted
#' suitability of about 0 (at most 1e-5) but a positive SE, which suggests the
#' SE and the prediction come from different models. Checks run on up to
#' \code{1e5} regularly sampled cells. They catch gross mismatches only: an SE
#' from a sibling model on the right scale passes them all.
#' \code{\link{rank_calculate}} adds one more: the \code{estimate} layer must
#' reproduce its \code{suitability}.
#'
#' \code{level} is nominal. An SE usually reflects only part of the uncertainty
#' (e.g. a forest's resampling variability, not model-structure error or the
#' calibration's own fit), and a calibration changes the size of the penalty
#' relative to the spread of the prediction. Compare levels within one surface,
#' not across models.
#'
#' @param suitability \code{SpatRaster} (or path) of the prediction, on the
#'   scale \code{se} belongs to (see Details).
#' @param se \code{SpatRaster} (or path) of its SE, on the same grid.
#' @param level One-sided confidence of the bound, in \eqn{[0.5, 1)}. The bound
#'   is the \code{1 - level} quantile: \code{0.8} gives the 20th percentile.
#'   Higher is more cautious.
#' @param scale \code{"response"} (default) or \code{"link"}.
#' @param transform Optional non-decreasing function applied to the prediction
#'   and the bound, e.g. a calibration. Default: identity on the response scale,
#'   \code{plogis} on the link scale.
#' @return A two-layer \code{SpatRaster}: \code{estimate}, the transformed
#'   prediction, and \code{lower}, the transformed bound. A missing SE gives a
#'   missing bound; an SE of 0 gives the prediction. \code{level} is stored in
#'   its metadata (\code{terra::metags}, kept when written to GeoTIFF).
#' @seealso \code{\link{rank_calculate}}
#' @examples
#' # A small surface: an uncalibrated vote fraction and its SE
#' mu <- terra::rast(nrows = 20, ncols = 20, xmin = 0, xmax = 20, ymin = 0,
#'   ymax = 20, vals = seq(0.01, 0.95, length.out = 400))
#' se <- mu * 0 + 0.05
#'
#' # 1. Uncalibrated prediction, SE on the same scale
#' lo <- suitability_lower(mu, se, level = 0.8)
#' lo
#'
#' # 2. Platt-calibrated prediction: give the raw prediction and SE, and the
#' # calibration as `transform`. rank_calculate() then checks that the
#' # `estimate` layer matches the calibrated surface it ranks on.
#' platt <- function(p) plogis(-0.05 + 0.69 * qlogis(clamp(p)))
#' lo_cal <- suitability_lower(mu, se, level = 0.8, transform = platt)
#'
#' # 3. A GLM or GAM linear predictor and its link-scale SE
#' eta <- log(mu / (1 - mu))
#' se_link <- se / (mu * (1 - mu))
#' lo_link <- suitability_lower(eta, se_link, level = 0.8, scale = "link")
#'
#' # Mismatches the checks catch
#' # a link-scale SE passed as a response-scale one
#' try(suitability_lower(mu, se_link))
#' # a percent-scale prediction
#' try(suitability_lower(mu * 100, se))
#' # a transform that reverses the order of cells
#' try(suitability_lower(mu, se, transform = function(p) 1 - p))
#' # an SE too large for the prediction in many cells (warning)
#' lo_wide <- suitability_lower(mu, mu * 0 + 0.3)
#' # a positive SE where the prediction is 0 (message)
#' mu0 <- terra::ifel(mu < 0.05, 0, mu)
#' lo_floor <- suitability_lower(mu0, se)
#' @export
suitability_lower <- function(
  suitability,
  se,
  level = 0.8,
  scale = c("response", "link"),
  transform = NULL
) {
  scale <- match.arg(scale)
  as_rast <- function(x) {
    if (inherits(x, "SpatRaster")) x else terra::rast(x)
  }
  mu <- as_rast(suitability)
  se <- as_rast(se)
  if (terra::nlyr(mu) != 1 || terra::nlyr(se) != 1) {
    stop("`suitability` and `se` must each be a single layer")
  }
  if (!terra::compareGeom(mu, se, stopOnError = FALSE)) {
    stop("`suitability` and `se` must be on the same grid")
  }
  if (!is.numeric(level) || length(level) != 1 || is.na(level) ||
        level < 0.5 || level >= 1) {
    stop("`level` must be a single number in [0.5, 1)")
  }
  if (is.null(transform)) {
    transform <- if (scale == "link") stats::plogis else identity
  }
  if (!is.function(transform)) {
    stop("`transform` must be a function")
  }

  .se_guard(mu, se, level, scale, transform)

  p <- 1 - level
  z <- stats::qnorm(level)
  out <- terra::lapp(c(mu, se), function(m, s) {
    lo <- if (scale == "response") .beta_lower(m, s, p) else m - z * s
    lo[is.na(s)] <- NA
    cbind(estimate = transform(m), lower = transform(lo))
  })
  names(out) <- c("estimate", "lower")
  terra::metags(out) <- c(lsed_level = as.character(level))
  out
}

# P from a suitability_lower() raster for rank_calculate(): checks that its
# `estimate` layer reproduces `suit` (same grid; within tol in at least 99% of
# up to n regularly sampled cells), then takes the unit mean of the `lower`
# layer (the cell value for point units). Returns list(p, level).
.lower_term <- function(lower, suit, patches, tol = 1e-4, n = 1e4) {
  lower <- if (inherits(lower, "SpatRaster")) lower else terra::rast(lower)
  if (terra::nlyr(lower) != 2 ||
        !all(c("estimate", "lower") %in% names(lower))) {
    stop(
      "`lower` must be the two-layer raster from suitability_lower() ",
      "(layers 'estimate' and 'lower')"
    )
  }
  mt <- terra::metags(lower)
  level <- if (is.data.frame(mt) && "lsed_level" %in% mt$name) {
    as.numeric(mt$value[mt$name == "lsed_level"][1])
  } else {
    NA_real_
  }
  if (!terra::compareGeom(lower, suit, stopOnError = FALSE)) {
    stop("`lower` and `suitability` must be on the same grid")
  }
  pair <- c(suit[[1]], lower[["estimate"]])
  v <- if (terra::ncell(pair) <= n) {
    terra::values(pair, mat = TRUE)
  } else {
    as.matrix(terra::spatSample(pair, n, method = "regular"))
  }
  v <- v[stats::complete.cases(v), , drop = FALSE]
  if (!nrow(v)) {
    stop("`lower` and `suitability` share no non-missing cells")
  }
  d <- abs(v[, 1] - v[, 2])
  if (mean(d > tol) > 0.01) {
    stop(sprintf(
      paste0(
        "the 'estimate' layer of `lower` does not reproduce `suitability` ",
        "(median |difference| %.3g; %.1f%% of sampled cells differ by more ",
        "than %g). Was suitability_lower() given a calibrated surface without ",
        "its `transform`, or a surface from a different model?"
      ),
      stats::median(d), 100 * mean(d > tol), tol
    ))
  }
  pts <- all(sf::st_geometry_type(patches) == "POINT")
  v <- terra::vect(sf::st_transform(patches, terra::crs(lower)))
  p <- if (pts) {
    terra::extract(lower[["lower"]], v, ID = FALSE)[[1]]
  } else {
    terra::extract(lower[["lower"]], v, fun = mean, na.rm = TRUE,
                   ID = FALSE)[[1]]
  }
  list(p = p, level = level)
}

# One-sided lower quantile p of a Beta with mean mu and SD sd (method of
# moments). SD 0 gives mu; where no Beta fits (sd^2 >= mu(1 - mu)) the limiting
# Bernoulli(mu) quantile is used (0 if p < 1 - mu, else 1).
.beta_lower <- function(mu, sd, p) {
  out <- mu
  pos <- !is.na(mu) & !is.na(sd) & sd > 0
  nu <- mu * (1 - mu) / sd^2 - 1
  fit <- pos & nu > 0
  bern <- pos & !fit
  out[bern] <- as.numeric(p >= 1 - mu[bern])
  # qbeta warns 'full precision may not have been achieved' at extreme shapes;
  # the values are still usable
  out[fit] <- suppressWarnings(stats::qbeta(
    p,
    mu[fit] * nu[fit],
    (1 - mu[fit]) * nu[fit]
  ))
  out
}

# Sanity checks on the inputs to suitability_lower(), run on a regular sample
# of up to n cells. Errors on impossible inputs, warns on an SE that looks to
# be on another scale, and messages on a positive SE where the prediction is 0.
.se_guard <- function(mu, se, level, scale, transform, n = 1e5) {
  v <- if (terra::ncell(mu) <= n) {
    terra::values(c(mu, se), mat = TRUE)
  } else {
    as.matrix(terra::spatSample(c(mu, se), n, method = "regular"))
  }
  m <- v[, 1]
  s <- v[, 2]
  ok <- !is.na(m) & !is.na(s)
  m <- m[ok]
  s <- s[ok]
  if (!length(m)) {
    stop("`suitability` and `se` share no non-missing cells")
  }
  if (any(s < 0)) {
    stop("`se` has negative values")
  }
  if (scale == "response") {
    if (any(m < 0 | m > 1)) {
      stop(
        "`suitability` has values outside [0, 1]. Is it a probability? ",
        "For a linear predictor use scale = \"link\"."
      )
    }
    if (any(s > 0.5)) {
      stop(
        "`se` exceeds 0.5, the largest SD a [0, 1] variable can have. ",
        "Is it on the link scale (use scale = \"link\") or a variance?"
      )
    }
    grid <- c(0, sort(unique(m)), 1)
  } else {
    grid <- sort(unique(c(m, m - stats::qnorm(level) * s)))
  }

  # transform: finite, inside [0, 1], non-decreasing over the inputs it will get
  tg <- transform(grid)
  if (length(tg) != length(grid) || any(!is.finite(tg))) {
    stop("`transform` must return one finite value per input")
  }
  if (any(tg < 0 | tg > 1)) {
    stop("`transform` must map into [0, 1]")
  }
  if (any(diff(tg) < 0)) {
    stop(
      "`transform` must be non-decreasing, or quantiles do not carry ",
      "through it"
    )
  }

  if (scale == "response") {
    mid <- m >= 0.05 & m <= 0.95
    bad <- if (any(mid)) mean(s[mid]^2 >= m[mid] * (1 - m[mid])) else 0
    if (bad > 0.01) {
      warning(sprintf(
        paste0(
          "%.1f%% of cells with suitability in [0.05, 0.95] have an SE no ",
          "distribution on [0, 1] can have; is `se` on another scale?"
        ),
        100 * bad
      ))
    }
    # 1e-5, not 1e-6: a clamped floor read back from float32 sits just above
    # 1e-6
    floor0 <- m <= 1e-5 & s > 0
    if (any(floor0)) {
      message(sprintf(
        paste0(
          "%.1f%% of cells have suitability of about 0 (at most 1e-5) but a ",
          "positive SE; the SE may ",
          "come from a different model than the prediction. Their bound is ",
          "about 0."
        ),
        100 * mean(floor0)
      ))
    }
  }
  invisible(TRUE)
}
