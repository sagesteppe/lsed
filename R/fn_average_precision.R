#' Exact per-point average precision (PR-AUC) at a target prevalence
#'
#' Average precision computed directly from predictions on evaluation data,
#' case-weighted to a target landscape prevalence with \code{\link{reweight}}.
#' While recall is prevalence-invariant, precision is not. Here the weights
#' re-price the PR curve. This is the exact route, used whenever the evaluation
#' set is available.
#'
#' @param truth Outcomes coded 1 (presence) / 0 (absence).
#' @param prob Predicted probabilities (or any score), same length as
#'   \code{truth}.
#' @param pi Target landscape prevalence in (0, 1).
#'
#' @return Scalar average precision, or \code{NA_real_} if a class is absent.
#' @seealso \code{\link{ap_binormal}} for the summary-metric counterpart.
#' @examples
#' truth <- c(1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0)
#' prob  <- c(0.62, 0.30, 0.55, 0.52, 0.22, 0.78, 0.45, 0.48, 0.18, 0.58,
#' 0.71, 0.35, 0.40, 0.12, 0.49, 0.66, 0.28, 0.15)
#' # average precision re-priced to a 5% landscape prevalence
#' ap_pointwise(truth, prob, pi = 0.05)
#' @export
ap_pointwise <- function(truth, prob, pi) {
  n1 <- sum(truth == 1)
  n0 <- sum(truth == 0)
  if (n1 == 0 || n0 == 0) {
    return(NA_real_)
  }
  w <- reweight(truth, pi)
  o <- order(prob, decreasing = TRUE)
  truth <- truth[o]
  w <- w[o]
  tpw <- cumsum(w * (truth == 1))
  fpw <- cumsum(w * (truth == 0))
  recall <- tpw / pi # total presence weight = pi
  prec <- tpw / (tpw + fpw)
  sum(c(recall[1], diff(recall)) * prec)
}

#' Reported precision-recall AUC (average precision) at the sample prevalence
#'
#' Average precision computed at the evaluation sample's native prevalence. This
#' is the ordinary (unweighted) PR-AUC a model reports from its evaluation set.
#' It is the precision-side sibling of the prevalence-invariant
#' \code{\link{roc_auc}}. It equals \code{\link{ap_pointwise}} evaluated at
#' \code{pi = mean(truth == 1)}, where the prevalence weights become uniform. To
#' re-price average precision to a different target prevalence, use
#' \code{\link{ap_pointwise}} directly.
#'
#' @param truth Outcomes coded 1 (presence) / 0 (absence).
#' @param prob Predicted probabilities or scores, same length as \code{truth}.
#'
#' @return Scalar average precision at the sample prevalence, or \code{NA_real_}
#'   if a class is absent.
#' @note Unlike \code{\link{roc_auc}}, average precision does not count true
#'   negatives, so easy absences do not inflate it directly. This is why it is
#'   the recommended anchor for curve reconstruction. Easy absences can still
#'   matter once precision is re-priced to a fixed prevalence, because they
#'   change the weight carried by false positives. This function is still a
#'   per-sample \emph{diagnostic}. To rebuild a prevalence-corrected decision
#'   curve, pass the reported value and the prevalence it was measured at to
#'   \code{\link{ap_scalar_to_prev}} or \code{\link{nb_binormal_band}}.
#' @seealso \code{\link{roc_auc}} (the discrimination diagnostic),
#'   \code{\link{ap_pointwise}} (re-price to a target prevalence),
#'   \code{\link{ap_scalar_to_prev}}, \code{\link{nb_binormal_band}}.
#' @examples
#' truth <- c(1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0)
#' prob  <- c(0.62, 0.30, 0.55, 0.52, 0.22, 0.78, 0.45, 0.48, 0.18, 0.58,
#' 0.71, 0.35, 0.40, 0.12, 0.49, 0.66, 0.28, 0.15)
#' pr_auc(truth, prob)   # average precision at the sample's own prevalence
#' @export
pr_auc <- function(truth, prob) {
  n1 <- sum(truth == 1)
  n0 <- sum(truth == 0)
  if (n1 == 0 || n0 == 0) {
    return(NA_real_)
  }
  ap_pointwise(truth, prob, pi = n1 / (n1 + n0))
}

#' Average precision of an equal-variance binormal ROC at a prevalence
#'
#' Average precision implied by an equal-variance binormal ROC with separation
#' \code{mu} (so \code{TPR = pnorm(qnorm(FPR) + mu)}), integrated at prevalence
#' \code{pi} by the trapezoid rule. This is the summary-metric route. Pair it
#' with \code{\link{ap_scalar_to_prev}} to turn a single reported PR-AUC into a
#' full, prevalence-corrected PR curve shape.
#'
#' @param mu Binormal separation (>= 0). Larger \code{mu} = better
#'   discrimination.
#' @param pi Prevalence in (0, 1) at which to price precision.
#' @param grid Number of recall points for the trapezoid integral.
#'
#' @return Scalar average precision.
#' @seealso \code{\link{ap_pointwise}}, \code{\link{ap_scalar_to_prev}}.
#' @examples
#' # average precision implied by a binormal ROC (mu = 1.5) at 5% prevalence
#' ap_binormal(mu = 1.5, pi = 0.05)
#' @export
ap_binormal <- function(mu, pi, grid = 4000) {
  # FPR ascending -> recall ascending
  f <- seq(1e-6, 1 - 1e-6, length.out = grid)
  tpr <- pnorm(qnorm(f) + mu) # recall (invariant with prevalence)
  prec <- (pi * tpr) / (pi * tpr + (1 - pi) * f)
  r <- c(0, tpr)
  p <- c(1, prec)
  sum(diff(r) * (head(p, -1) + tail(p, -1)) / 2) # trapezoid AP
}

#' Correct a scalar PR-AUC from its design prevalence to a target prevalence
#'
#' Given a reported PR-AUC (`scalar`) measured at design prevalence \code{pi0},
#' this recovers the equal-variance binormal ROC that reproduces it
#' (\code{\link{ap_binormal}}). It then re-integrates precision at
#' \code{pi_target}. Use it when only a summary PR-AUC and the prevalence it was
#' measured at are available.
#'
#' @param pr_auc Reported PR-AUC (average precision) at the design prevalence.
#' @param pi0 Design/evaluation prevalence the \code{pr_auc} was measured at.
#' @param pi_target Target landscape prevalence to re-price to.
#' @param grid Number of recall points passed to \code{\link{ap_binormal}}.
#'
#' @return List with \code{ap_target} (PR-AUC at \code{pi_target}), the fitted
#'   \code{mu}, and the \code{implied_roc_auc} = \code{pnorm(mu / sqrt(2))}.
#' @examples
#' # re-price a reported PR-AUC of 0.60 (measured at 40% prevalence) to 5%
#' ap_scalar_to_prev(pr_auc = 0.60, pi0 = 0.40, pi_target = 0.05)
#' @export
ap_scalar_to_prev <- function(pr_auc, pi0, pi_target, grid = 20000) {
  mu <- uniroot(
    function(m) ap_binormal(m, pi0, grid = grid) - pr_auc,
    c(1e-3, 8)
  )$root
  list(
    ap_target = ap_binormal(mu, pi_target, grid = grid),
    mu = mu,
    implied_roc_auc = pnorm(mu / sqrt(2))
  )
}

#' Exact precision-recall curve at a target prevalence
#'
#' Full PR curve from point-level predictions, case-weighted to prevalence
#' \code{pi} with \code{\link{reweight}}. The point-level analogue of
#' \code{\link{ap_pointwise}} (which integrates this curve).
#'
#' @param truth Outcomes coded 1 / 0.
#' @param prob Predicted probabilities/scores.
#' @param pi Target prevalence in (0, 1).
#'
#' @return \code{data.frame} with columns \code{recall} and \code{precision},
#'   ordered by descending score.
#' @examples
#' truth <- c(1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0)
#' prob  <- c(0.62, 0.30, 0.55, 0.52, 0.22, 0.78, 0.45, 0.48, 0.18, 0.58,
#' 0.71, 0.35, 0.40, 0.12, 0.49, 0.66, 0.28, 0.15)
#' head(pr_curve_exact(truth, prob, pi = 0.05))
#' @export
pr_curve_exact <- function(truth, prob, pi) {
  w <- reweight(truth, pi)
  o <- order(prob, decreasing = TRUE)
  truth <- truth[o]
  w <- w[o]
  tpw <- cumsum(w * (truth == 1))
  fpw <- cumsum(w * (truth == 0))
  data.frame(recall = tpw / pi, precision = tpw / (tpw + fpw))
}

#' Reconstructed precision-recall curve from a binormal ROC at a prevalence
#'
#' PR curve implied by an equal-variance binormal ROC (separation \code{mu}) at
#' prevalence \code{pi}. The point-level analogue of \code{\link{ap_binormal}}
#' and the summary-metric counterpart of \code{\link{pr_curve_exact}}.
#'
#' @param mu Binormal separation (>= 0).
#' @param pi Prevalence in (0, 1).
#' @param grid Number of recall points on the curve.
#'
#' @return \code{data.frame} with columns \code{recall} and \code{precision}.
#' @examples
#' head(pr_curve_binormal(mu = 1.5, pi = 0.05))
#' @export
pr_curve_binormal <- function(mu, pi, grid = 400) {
  r <- seq(1e-3, 1 - 1e-3, length.out = grid)
  fpr <- pnorm(qnorm(r) - mu) # invert TPR = pnorm(qnorm(FPR) + mu)
  o <- pi / (1 - pi)
  data.frame(recall = r, precision = (o * r) / (o * r + fpr))
}

#' Normalised average precision (nAP)
#'
#' Rescales average precision (PR-AUC) so that it can be compared across
#' evaluation sets with different prevalences. A no-skill classifier has
#' average precision equal to the prevalence \code{pi}, so the raw value moves
#' with prevalence. \code{nAP = (ap - pi) / (1 - pi)} puts the no-skill
#' baseline at 0 and a perfect ranking at 1. Values below 0 are worse than
#' random.
#'
#' \code{pi} must be the prevalence \code{ap} was measured at: the evaluation
#' set's observed prevalence for field data, or \code{1 / (1 + ratio)} for a
#' hold-out built with \code{ratio} pseudo-absences per presence.
#'
#' @param ap Average precision (PR-AUC), e.g. from \code{\link{pr_auc}}.
#'   Vectorised.
#' @param pi Prevalence \code{ap} was measured at, in (0, 1). Recycled against
#'   \code{ap}.
#'
#' @return Numeric vector of nAP values, the length of the longer input.
#' @seealso \code{\link{pr_auc}}, \code{\link{ap_pointwise}}.
#' @examples
#' truth <- c(1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1, 0, 0)
#' prob  <- c(0.62, 0.30, 0.55, 0.52, 0.22, 0.78, 0.45, 0.48, 0.18, 0.58,
#' 0.71, 0.35, 0.40, 0.12, 0.49, 0.66, 0.28, 0.15)
#' nap(pr_auc(truth, prob), pi = mean(truth))
#' # hold-outs built at 1:1, 1:5 and 1:10 presence:pseudo-absence ratios
#' nap(c(0.80, 0.55, 0.40), pi = 1 / (1 + c(1, 5, 10)))
#' @export
nap <- function(ap, pi) {
  stopifnot(is.numeric(pi), all(pi > 0 & pi < 1, na.rm = TRUE))
  (ap - pi) / (1 - pi)
}
