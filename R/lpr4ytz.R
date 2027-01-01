#' Estimate the local persuasion rate
#'
#' @description Estimates the local persuasion rate (LPR) for compliers. Requires a
#'   binary outcome \code{y}, a binary treatment \code{t}, and a binary
#'   instrument \code{z}. Covariates \code{x} are optional. When covariates
#'   are absent, the function returns standard errors and confidence intervals.
#'   With covariates, \code{model = "no_interaction"} fits one regression with
#'   \code{z} and \code{x}; \code{model = "interaction"} fits separate models by
#'   instrument group and does not report analytical standard errors.
#'
#' @param y character, outcome variable name (binary 0/1)
#' @param t character, treatment variable name (binary 0/1)
#' @param z character, instrument variable name (binary 0/1)
#' @param x optional character, vector of covariates. Defaults to \code{NULL}.
#' @param model character, model specification: "no_interaction" or "interaction". Defaults
#'   to \code{no_interaction}.
#' @param data data.frame containing variables
#'
#' @return A list with:
#' \itemize{
#'   \item \code{lpr}: Estimated Local Persuasion Rate
#'   \item \code{se}: Standard error of the estimate (NA under interaction model)
#'   \item \code{ci_lb}: Lower bound of the confidence interval
#'   \item \code{ci_ub}: Upper bound of the confidence interval
#'   \item \code{n}: Sample size
#'   \item \code{outcome}: Outcome variable name
#'   \item \code{treatment}: Treatment variable name
#'   \item \code{instrument}: Instrument variable name
#'   \item \code{covariates}: Covariates used in estimation
#'   \item \code{model}: Model specification used
#'   \item \code{case}: Estimation case used ("interaction" or "no_interaction")
#'   \item \code{class}: S3 class label ("lpr4ytz")
#' }
#'
#'
#' @references Sung Jae Jun and Sokbae Lee (2023). Identifying the Effect of
#'   Persuasion. _Journal of Political Economy_, 131(8).
#'   <doi:10.1086/724114>
#'
#'
#' @examples
#' # Example 1: No covariates
#' lpr4ytz(
#'   y    = "voteddem_all",
#'   t    = "readsome",
#'   z    = "post",
#'   data = GKB
#' )
#'
#' # Example 2: With covariate, no-interaction model
#' lpr4ytz(
#'   y     = "voteddem_all",
#'   t     = "readsome",
#'   z     = "post",
#'   x     = "MZwave2",
#'   data = GKB
#' )
#'
#' # Example 3: With covariate, interaction model
#' lpr4ytz(
#'   y     = "voteddem_all",
#'   t     = "readsome",
#'   z     = "post",
#'   x     = "MZwave2",
#'   model = "interaction",
#'   data  = GKB
#' )
#'
#'
#' @export
lpr4ytz <- function(y, t, z, x = NULL, model = "no_interaction", data) {

  model <- match.arg(model, c("no_interaction", "interaction"))

  if (model == "interaction" && is.null(x)) {
    warning("model='interaction' ignored because X is NULL")
    model <- "no_interaction"
  }

  y_vec <- data[[y]]
  t_vec <- data[[t]]
  z_vec <- data[[z]]

  # Check for missing values in outcome, treatment and instrument
  if (anyNA(y_vec)) stop(paste0("remove or impute NA in ", y, " before proceeding. Must be binary."))
  if (anyNA(t_vec)) stop(paste0("remove or impute NA in ", t, " before proceeding. Must be binary."))
  if (anyNA(z_vec)) stop(paste0("remove or impute NA in ", z, " before proceeding. Must be binary."))

  # Check for missing values in covariates
  if (!is.null(x)) {
    x_frame <- model.frame(reformulate(x), data = data, na.action = na.pass)
    if (anyNA(x_frame)) stop("remove or impute NA in the covariates (x) before proceeding.")
  }

  # Check binary variables
  if (!all(y_vec %in% c(0,1))) stop(paste0(y, " must be binary"))
  if (!all(t_vec %in% c(0,1))) stop(paste0(t, " must be binary"))
  if (!all(z_vec %in% c(0,1))) stop(paste0(z, " must be binary"))

  # lpr denominator
  data$den_lpr <- (1 - y_vec) * (1 - t_vec)

  # No covariates or no interaction

  if (is.null(x) || model == "no_interaction") {

    fmla <- if (!is.null(x)) paste(c(z, x), collapse = " + ") else z

    fit_num <- lm(as.formula(paste(y, "~", fmla)), data = data)
    fit_den <- lm(as.formula(paste("den_lpr ~", fmla)), data = data)

    X1 <- model.matrix(fit_num)
    X2 <- model.matrix(fit_den)

    e1 <- residuals(fit_num)
    e2 <- residuals(fit_den)

    # sandwich vcov
    n <- nrow(data)
    B1 <- solve(crossprod(X1))
    B2 <- solve(crossprod(X2))

    k1 <- ncol(X1)
    k2 <- ncol(X2)
    k <- k1 + k2

    B <- matrix(0, k, k)
    B[1:k1, 1:k1] <- B1
    B[(k1+1):k, (k1+1):k] <- B2

    S1 <- X1 * e1
    S2 <- X2 * e2

    M <- rbind(
      cbind(crossprod(S1), crossprod(S1, S2)),
      cbind(t(crossprod(S1, S2)), crossprod(S2))
    )

    V <- B %*% M %*% B
    V <- V * (n / (n - 1)) # Stata small sample adjustment

    # extract coefficients
    beta_num <- coef(fit_num)[z]
    beta_den <- coef(fit_den)[z]

    idx1 <- which(colnames(X1) == z)
    idx2 <- k1 + which(colnames(X2) == z)

    # LPR estimate
    lpr <- beta_num / (-beta_den)

    # delta method gradient
    G <- matrix(0, nrow = 1, ncol = k)
    G[1, idx1] <- 1 / (-beta_den)
    G[1, idx2] <- beta_num / (beta_den^2)

    se <- sqrt(G %*% V %*% t(G))

    # 95% CI
    z_score <- qnorm(0.975)

    ci_lb <- max(0, lpr - z_score * se)
    ci_ub <- min(1, lpr + z_score * se)

    res <- list(
      lpr = as.numeric(unlist(lpr)),
      se = as.numeric(unlist(se)),
      ci_lb = as.numeric(unlist(ci_lb)),
      ci_ub = as.numeric(unlist(ci_ub)),
      n = n,
      outcome = y,
      treatment = t,
      instrument = z,
      covariates = x,
      model = model
    )

    class(res) <- "lpr4ytz"
    return(res)
  }

  # With covariates and interaction
  else {

    fmla <- paste(x, collapse = " + ")

    get_pred <- function(outcome, val) {

      df_sub <- data[z_vec == val, , drop = FALSE]
      subgroup <- if (val == 1) "z=1" else "z=0"

      fit <- tryCatch(
        lm(as.formula(paste(outcome, "~", fmla)), data = df_sub),
        error = function(e) {
          stop("interaction model failed for ", subgroup, " subgroup: ", conditionMessage(e))
        },
        warning = function(w) {
          warning("interaction model warning for ", subgroup, " subgroup: ", conditionMessage(w))
          suppressWarnings(lm(as.formula(paste(outcome, "~", fmla)), data = df_sub))
        }
      )

      pred <- predict(fit, newdata = data)
      return(pmin(pmax(pred, 0), 1))
    }

    y1 <- get_pred(y, 1)
    y0 <- get_pred(y, 0)

    den1 <- get_pred("den_lpr", 1)
    den0 <- get_pred("den_lpr", 0)

    num <- mean(y1 - y0)
    den <- mean(den0 - den1)
    lpr <- num / den

    res <- list(
      lpr = as.numeric(unlist(lpr)),
      se = NA_real_,
      ci_lb = NA_real_,
      ci_ub = NA_real_,
      n = nrow(data),
      outcome = y,
      treatment = t,
      instrument = z,
      covariates = x,
      model = model,
      note = "Use bootstrap for SE (recommended 1000 reps)"
    )

    class(res) <- "lpr4ytz"
    return(res)
  }

}
