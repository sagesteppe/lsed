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
#' Cox (logistic) calibration of predicted probabilities against observed
#' outcomes (Cox 1958). The \strong{slope} comes from
#' \code{glm(truth ~ logit(prob))}: 1 for well-spread predictions, < 1 if the
#' model is over-confident (probabilities too close to 0 / 1 for how well it
#' discriminates), > 1 if under-confident. The \strong{intercept}
#' ("calibration-in-the-large") comes from the same model with the logit held
#' fixed as an offset (slope forced to 1): 0 when predictions are right on
#' average, negative when the model over-predicts presence, positive when it
#' under-predicts.
#'
#' The intercept is solved directly from its score equation,
#' \code{sum(w * (truth - plogis(a + logit(prob)))) = 0}, which is monotone in
#' \code{a} with a single root. \code{glm(truth ~ 1, offset = logit(prob))} can
#' diverge under near-separation while still reporting convergence.
#'
#' @param truth Outcomes coded 1 / 0 (numeric, or a factor with levels
#'   \code{"0"} and \code{"1"}).
#' @param prob Predicted probabilities. Clamped with \code{\link{clamp}} so the
#'   logits stay finite.
#' @param weights Optional case weights, e.g. from \code{\link{reweight}} to
#'   score the predictions at a target prevalence. \code{NULL} (default) gives
#'   every point weight 1. With weights both fits are weighted and the standard
#'   errors are sandwich (HC0) errors, because model-based errors would treat
#'   the weights as replicate counts.
#' @param se Logical. If \code{TRUE}, also return the standard errors.
#' @param max_coef Separation guard. A slope fit that did not converge or has
#'   any |coefficient| >= \code{max_coef}, or an intercept with |value| >=
#'   \code{max_coef}, is returned as \code{NA}. \code{Inf} turns the guard off
#'   and always returns the estimate.
#'
#' @return Named numeric vector \code{c(cox_intercept, cox_slope)}; with
#'   \code{se = TRUE}, also \code{cox_intercept_se} and \code{cox_slope_se}.
#'   Any entry may be \code{NA_real_}.
#' @references Cox, D. R. (1958). Two further applications of a model for
#'   binary regression. \emph{Biometrika} 45, 562--565.
#' @examples
#' truth <- c(1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0)
#' prob  <- c(0.62, 0.30, 0.55, 0.52, 0.22, 0.78, 0.45, 0.48, 0.18, 0.58,
#' 0.71, 0.35, 0.40, 0.12, 0.49, 0.66, 0.28, 0.15)
#' cox_calibration(truth, prob)
#' # with standard errors, scored as if presences were 5% of the landscape
#' cox_calibration(truth, prob, weights = reweight(truth, 0.05), se = TRUE)
#' @export
cox_calibration <- function(truth, prob, weights = NULL, se = FALSE,
                            max_coef = 15) {
  truth <- as.numeric(as.character(truth))
  weighted <- !is.null(weights)
  if (!weighted) weights <- rep(1, length(truth))
  stopifnot(length(prob) == length(truth), length(weights) == length(truth))
  lp <- qlogis(clamp(prob))
  guard <- is.finite(max_coef)

  # quasibinomial: same estimates as binomial, no non-integer-weights warning
  fit_slope <- tryCatch(
    glm(truth ~ lp, family = if (weighted) quasibinomial else binomial,
        weights = weights),
    error = function(e) NULL
  )
  slope_ok <- !is.null(fit_slope) &&
    (!guard || (fit_slope$converged && !anyNA(coef(fit_slope)) &&
                  all(abs(coef(fit_slope)) < max_coef)))
  slope <- if (slope_ok) unname(coef(fit_slope)[2]) else NA_real_

  intercept <- tryCatch(
    uniroot(function(a) sum(weights * (truth - plogis(a + lp))),
            interval = c(-50, 50), tol = 1e-10)$root,
    error = function(e) NA_real_
  )
  if (guard && !is.na(intercept) && abs(intercept) >= max_coef) {
    intercept <- NA_real_
  }

  out <- c(cox_intercept = intercept, cox_slope = slope)
  if (!se) return(out)

  intercept_se <- slope_se <- NA_real_
  if (!is.na(intercept)) {
    fp <- plogis(intercept + lp)
    info <- sum(weights * fp * (1 - fp))
    intercept_se <- if (weighted) {
      sqrt(sum((weights * (truth - fp))^2)) / info
    } else {
      1 / sqrt(info)
    }
  }
  if (!is.na(slope)) {
    slope_se <- if (weighted) {
      # HC0 sandwich, (X'WX)^-1 [sum s_i s_i'] (X'WX)^-1, from the final IRLS
      # weights and working residuals (identical to sandwich::sandwich()).
      X <- model.matrix(fit_slope)
      s_i <- X * (residuals(fit_slope, "working") * weights(fit_slope, "working"))
      bread <- summary.glm(fit_slope)$cov.unscaled
      sqrt((bread %*% crossprod(s_i) %*% bread)[2, 2])
    } else {
      sqrt(vcov(fit_slope)[2, 2])
    }
  }
  c(out, cox_intercept_se = intercept_se, cox_slope_se = slope_se)
}

#' Recalibrate predicted probabilities to a target prevalence (logit shift)
#'
#' Shift predictions on the logit scale from their observed prevalence
#' \code{p_obs} to a target prevalence \code{pi}, leaving relative ordering
#' intact. The shift is \code{plogis(logit(prob) - logit(p_obs) + logit(pi))}.
#' Inputs are clamped with \code{\link{clamp}} to keep the logits finite.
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
