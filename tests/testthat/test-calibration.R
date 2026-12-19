test_that("clamp bounds probabilities and leaves interior values untouched", {
  expect_equal(clamp(c(0, 1), eps = 1e-6), c(1e-6, 1 - 1e-6))
  p <- c(0.2, 0.5, 0.8)
  expect_equal(clamp(p), p)
  expect_true(all(clamp(c(-5, 5)) >= 1e-6 & clamp(c(-5, 5)) <= 1 - 1e-6))
})

test_that("cox_calibration returns the documented, named pair", {
  set.seed(20)
  truth <- rbinom(200, 1, 0.3)
  prob <- plogis(rnorm(200))
  cc <- cox_calibration(truth, prob)
  expect_named(cc, c("cox_intercept", "cox_slope"))
  expect_length(cc, 2)
})

test_that("a perfectly calibrated large sample recovers slope 1, intercept 0", {
  set.seed(21)
  n <- 20000
  # true linear predictor
  lp <- rnorm(n, 0, 1.5)
  prob <- plogis(lp)
  # outcomes drawn from those same probs
  truth <- rbinom(n, 1, prob)
  cc <- cox_calibration(truth, prob)
  expect_equal(unname(cc["cox_slope"]), 1, tolerance = 0.1)
  expect_equal(unname(cc["cox_intercept"]), 0, tolerance = 0.1)
})

test_that("separated fits are dropped to NA rather than returning huge coefs", {
  # a cleanly separating predictor on the usual scale makes the slope diverge
  # (|coef| >= 15), which the guard should turn into NA instead of a huge
  # number.
  truth <- c(0, 0, 0, 1, 1, 1)
  prob <- c(0.1, 0.2, 0.3, 0.7, 0.8, 0.9)
  cc <- suppressWarnings(cox_calibration(truth, prob))
  expect_true(is.na(cc["cox_slope"]))
})

test_that("recalibration is identity when p_obs equals target", {
  prob <- c(0.1, 0.3, 0.5, 0.7, 0.9)
  expect_equal(
    recalibrate_to_prevalence(prob, p_obs = 0.4, pi = 0.4),
    prob,
    tolerance = 1e-6
  )
})

test_that("recalibration preserves ordering and moves with the target", {
  prob <- c(0.1, 0.3, 0.5, 0.7, 0.9)
  down <- recalibrate_to_prevalence(prob, p_obs = 0.4, pi = 0.05)
  up <- recalibrate_to_prevalence(prob, p_obs = 0.4, pi = 0.60)
  # rank order intact
  expect_equal(order(down), order(prob))
  # lower target prevalence lowers probs
  expect_true(all(down < prob))
  # higher target raises them
  expect_true(all(up > prob))
})

test_that("max_coef = Inf turns the separation guard off", {
  truth <- c(0, 0, 0, 1, 1, 1)
  prob <- c(0.1, 0.2, 0.3, 0.7, 0.8, 0.9)
  cc <- suppressWarnings(cox_calibration(truth, prob, max_coef = Inf))
  expect_false(is.na(cc["cox_slope"]))
  expect_gt(abs(cc[["cox_slope"]]), 15)
})

test_that("a huge recalibration intercept is dropped to NA by the guard", {
  # predictions pinned at the clamp floor (logit ~ -13.8) with 90% positives
  # need an intercept of ~16 to match the base rate, past max_coef = 15.
  truth <- c(rep(1, 9), 0)
  prob <- rep(1e-6, 10)
  cc <- suppressWarnings(cox_calibration(truth, prob))
  expect_true(is.na(cc[["cox_intercept"]]))
  cc_off <- suppressWarnings(cox_calibration(truth, prob, max_coef = Inf))
  expect_gt(cc_off[["cox_intercept"]], 15)
})

test_that("constant predictions give an NA slope rather than an error", {
  # lp has no variance, so glm returns an NA coefficient for it
  truth <- c(0, 1, 0, 1, 1)
  prob <- rep(0.4, 5)
  cc <- cox_calibration(truth, prob, se = TRUE)
  expect_true(is.na(cc[["cox_slope"]]))
  expect_true(is.na(cc[["cox_slope_se"]]))
  expect_equal(plogis(cc[["cox_intercept"]] + qlogis(0.4)), 0.6,
               tolerance = 1e-6)
})

test_that("a glm failure gives an NA slope but keeps the intercept", {
  # glm refuses negative weights; the uniroot intercept does not care
  truth <- c(0, 1, 0, 1, 1, 0)
  prob <- c(0.2, 0.7, 0.3, 0.6, 0.8, 0.4)
  w <- c(1, 1, 1, 1, 1, -1)
  cc <- cox_calibration(truth, prob, weights = w, se = TRUE, max_coef = Inf)
  expect_true(is.na(cc[["cox_slope"]]))
  expect_true(is.na(cc[["cox_slope_se"]]))
  expect_true(is.finite(cc[["cox_intercept"]]))
})

test_that("a uniroot failure gives an NA intercept but keeps the slope", {
  # an NA label makes the intercept score NA, so uniroot errors; glm drops
  # the row via na.action and still fits a slope
  truth <- c(0, 1, NA, 1, 0, 1)
  prob <- c(0.2, 0.6, 0.5, 0.4, 0.3, 0.7)
  cc <- suppressWarnings(
    cox_calibration(truth, prob, se = TRUE, max_coef = Inf)
  )
  expect_true(is.na(cc[["cox_intercept"]]))
  expect_true(is.na(cc[["cox_intercept_se"]]))
  expect_true(is.finite(cc[["cox_slope"]]))
})

test_that("se = TRUE adds standard errors; unit weights match unweighted estimates", {
  set.seed(22)
  truth <- rbinom(300, 1, 0.3)
  prob <- plogis(rnorm(300, -0.8))
  cc <- cox_calibration(truth, prob, se = TRUE)
  expect_named(cc, c("cox_intercept", "cox_slope", "cox_intercept_se", "cox_slope_se"))
  expect_true(all(cc[3:4] > 0))
  cw <- cox_calibration(truth, prob, weights = rep(1, 300), se = TRUE)
  expect_equal(cw[1:2], cc[1:2], tolerance = 1e-6)
})

test_that("the intercept solves its score equation and factors are accepted", {
  set.seed(23)
  truth <- rbinom(200, 1, 0.4)
  prob <- plogis(rnorm(200))
  cc <- cox_calibration(factor(truth, levels = c(0, 1)), prob)
  ref <- unname(coef(glm(truth ~ 1, offset = qlogis(prob), family = binomial)))
  expect_equal(unname(cc["cox_intercept"]), ref, tolerance = 1e-6)
})

test_that("weighted fits give sandwich SEs that match the HC0 formula", {
  set.seed(24)
  truth <- rbinom(400, 1, 0.3)
  prob <- plogis(rnorm(400, -0.5))
  w <- reweight(truth, 0.05)
  cc <- cox_calibration(truth, prob, weights = w, se = TRUE)
  lp <- qlogis(prob)
  fit <- suppressWarnings(glm(truth ~ lp, family = quasibinomial, weights = w))
  X <- cbind(1, lp)
  mu <- fitted(fit)
  B <- solve(crossprod(X, X * (w * mu * (1 - mu))))
  M <- crossprod(X * (w * (truth - mu)))
  expect_equal(unname(cc["cox_slope_se"]), sqrt((B %*% M %*% B)[2, 2]), tolerance = 1e-6)
  if (requireNamespace("sandwich", quietly = TRUE)) {
    expect_equal(unname(cc["cox_slope_se"]),
                 sqrt(sandwich::sandwich(fit)[2, 2]), tolerance = 1e-10)
  }
})
