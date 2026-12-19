#' lsed: Prevalence-corrected evaluation of species-distribution predictions
#'
#' Helper functions behind the decision-curve manuscript. They provide case
#' weights that re-price an evaluation sample to a target landscape prevalence.
#' They also provide the prevalence-invariant ROC-AUC, average-precision and
#' net-benefit summaries, in both the exact point-level route and the
#' equal-variance binormal route, and Cox calibration of evaluation set
#' predictions.
#'
#' @keywords internal
#' @importFrom stats glm binomial quasibinomial coef vcov model.matrix
#' @importFrom stats residuals weights summary.glm
#' @importFrom stats qlogis plogis pnorm qnorm uniroot setNames
#' @importFrom utils head tail
"_PACKAGE"
