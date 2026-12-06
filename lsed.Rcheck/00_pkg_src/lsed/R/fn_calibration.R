#' Clamp probabilities away from 0 and 1
#'
#' Bound probabilities into \code{[eps, 1 - eps]} so that logit transforms stay
#' finite. Used by the calibration helpers before \code{\link[stats]{qlogis}}.
#'
#' @param p Numeric vector of probabilities.
#' @param eps Small margin. Values are clamped to \code{[eps, 1 - eps]}.
#'
#' @return Numeric vector the same length as \code{p}.
#' @examples
#' clamp(c(0, 0.5, 1))   # the 0 and 1 are nudged inside (0, 1)
#' @export
clamp <- function(p, eps = 1e-6) {
  pmin(pmax(p, eps), 1 - eps)
}

#' Cox calibration intercept and slope on evaluation set predictions
#'
#' Cox (logistic) calibration of predicted probabilities against observed outcomes. The
#' slope comes from \code{glm(truth ~ logit(prob))}. The intercept
#' ("calibration-in-the-large") comes from \code{glm(truth ~ 1, offset = logit(prob))}.
#' Separated or non-converging fits (|coef| >= 15) are dropped to \code{NA}.
#'
#' @param truth Outcomes coded 1 / 0.
#' @param prob Predicted probabilities.
#'
#' @return Named numeric vector \code{c(cox_intercept, cox_slope)}. Either entry
#'   may be \code{NA_real_}.
#' @examples
#' truth <- c(1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0)
#' prob  <- c(0.62, 0.30, 0.55, 0.52, 0.22, 0.78, 0.45, 0.48, 0.18, 0.58,
#'            0.71, 0.35, 0.40, 0.12, 0.49, 0.66, 0.28, 0.15)
#' cox_calibration(truth, prob)
#' @export
cox_calibration <- function(truth, prob) {
  lp <- qlogis(clamp(prob))
  fit_slope <- tryCatch(
    glm(truth ~ lp, family = binomial),
    error = function(e) NULL
  )
  fit_intc <- tryCatch(
    glm(truth ~ 1, offset = lp, family = binomial),
    error = function(e) NULL
  )
  ok <- function(f) !is.null(f) && f$converged && all(abs(coef(f)) < 15)
  c(
    cox_intercept = if (ok(fit_intc)) unname(coef(fit_intc)[1]) else NA_real_,
    cox_slope = if (ok(fit_slope)) unname(coef(fit_slope)[2]) else NA_real_
  )
}

#' Recalibrate predicted probabilities to a target prevalence (logit shift)
#'
#' Shift predictions on the logit scale from their observed prevalence \code{p_obs} to a
#' target prevalence \code{pi}, leaving relative ordering intact. The shift is
#' \code{plogis(logit(prob) - logit(p_obs) + logit(pi))}. Inputs are clamped with
#' \code{\link{clamp}} to keep the logits finite.
#'
#' @param prob Predicted probabilities.
#' @param p_obs Prevalence the predictions were produced at.
#' @param pi Target landscape prevalence in (0, 1).
#'
#' @return Numeric vector of recalibrated probabilities.
#' @examples
#' prob <- c(0.2, 0.4, 0.6, 0.8)
#' # shift predictions made at 40% prevalence down to a 5% landscape prevalence
#' recalibrate_to_prevalence(prob, p_obs = 0.4, pi = 0.05)
#' @export
recalibrate_to_prevalence <- function(prob, p_obs, pi) {
  plogis(qlogis(clamp(prob)) - qlogis(clamp(p_obs)) + qlogis(pi))
}
