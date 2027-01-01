#' Estimate the upper bound of the average persuasion rate
#'
#' @description Estimates the upper bound on the average persuasion rate (APR)
#'   under Theorem 2 of Jun and Lee (2023). It assumes monotone treatment response and requires joint observability of the binary outcome, binary
#'   treatment, and binary instrument. Covariates may optionally be supplied,
#'   in which case separate models are fit on the z = 1 and z = 0 subgroups and
#'   standard errors are not available. With covariates, there are two model
#'   specifications: `no_interaction`and `interaction`.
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
#'   \item \code{ub_coef}: Upper bound estimate of APR
#'   \item \code{ub_se}: Standard error (NA if covariates are used)
#'   \item \code{ci_lb}: Lower bound of 95\% CI (NA if covariates used)
#'   \item \code{ci_ub}: Upper bound of 95\% CI (NA if covariates used)
#'   \item \code{outcome}: Outcome variable name
#'   \item \code{treatment}: Treatment variable name
#'   \item \code{instrument}: Instrument variable name
#'   \item \code{covariates}: Covariates used (if any)
#'   \item \code{model}: Model specification
#'   \item \code{n}: Sample size
#'   \item \code{class}: S3 class label ("aprub")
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
#' aprub(y = "voteddem_all", t = "readsome", z = "post", data = GKB)
#'
#' # Example 2: With covariate
#' aprub(y = "voteddem_all", t = "readsome", z = "post", x = "MZwave2", data = GKB)
#'
#' # Example 3: Estimate by the covariate
#' gkb_groups <- split(GKB, GKB$MZwave2)
#' lapply(gkb_groups, function(sub_data) {
#'   aprub(y = "voteddem_all", t = "readsome", z = "post", data = sub_data)
#' })
#'
#'
#' @export
aprub <- function(y, t, z, x = NULL, model = "no_interaction", data) {

  model <- match.arg(model, c("no_interaction", "interaction"))

  if (model == "interaction" && is.null(x)) {
    warning("model='interaction' ignored because X is NULL")
    model <- "no_interaction"
  }

  y_vec <- data[[y]]
  z_vec <- data[[z]]
  t_vec <- data[[t]]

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

  data$A <- y_vec * t_vec + (1 - t_vec)
  data$B <- y_vec * (1 - t_vec)

  # Case 1: No covariates
  if (is.null(x)) {

    fA <- lm(as.formula(paste("A ~", z)), data = data)
    fB <- lm(as.formula(paste("B ~", z)), data = data)

    alpha_0 <- coef(fA)["(Intercept)"]
    alpha_1 <- coef(fA)[z]
    beta_0  <- coef(fB)["(Intercept)"]

    ub_coef <- (alpha_0 + alpha_1 - beta_0) / (1 - beta_0)

    # sandwich vcov
    n <- nrow(data)
    X1 <- model.matrix(fA)
    X2 <- model.matrix(fB)

    e1 <- residuals(fA)
    e2 <- residuals(fB)

    B1 <- solve(crossprod(X1))
    B2 <- solve(crossprod(X2))

    k1 <- ncol(X1)
    k2 <- ncol(X2)
    k <- k1 + k2

    # bread
    B <- matrix(0, k, k)
    B[1:k1, 1:k1] <- B1
    B[(k1+1):k, (k1+1):k] <- B2

    # meat
    S1 <- X1 * e1
    S2 <- X2 * e2

    M <- rbind(
      cbind(crossprod(S1), crossprod(S1, S2)),
      cbind(t(crossprod(S1, S2)), crossprod(S2))
    )

    V <- B %*% M %*% B
    V <- V * (n / (n - 1)) # Stata small-sample correction

    # delta methodc(analogous to Stata nlcom)
    idx_a0 <- which(colnames(X1) == "(Intercept)")
    idx_a1 <- which(colnames(X1) == z)
    idx_b0 <- k1 + which(colnames(X2) == "(Intercept)")

    G <- matrix(0, nrow = 1, ncol = k)
    G[1, idx_a0] <- 1 / (1 - beta_0)
    G[1, idx_a1] <- 1 / (1 - beta_0)
    G[1, idx_b0] <- (alpha_0 + alpha_1 - 1) / ((1 - beta_0)^2)

    se <- sqrt(as.numeric(G %*% V %*% t(G)))

    z_score <- qnorm(0.975)

    ci_lb <- ub_coef - z_score * se
    ci_ub <- ub_coef + z_score * se

    res <- list(
      ub_coef = as.numeric(unlist(ub_coef)),
      ub_se   = as.numeric(unlist(se)),
      ci_lb = as.numeric(unlist(ci_lb)),
      ci_ub = as.numeric(unlist(ci_ub)),
      outcome = y,
      treatment = t,
      instrument = z,
      covariates = x,
      model = model,
      n = n
    )

    class(res) <- "aprub"
    return(res)
  }

  # Case 2: With covariates
  else {

    fmla <- paste(x, collapse = " + ")
    # "Using formula(x) is deprecated when x is a character vector of length > 1.\n  Consider formula(paste(x, collapse = \" \")) instead."
    #Using formula(x) is deprecated when x is a character vector of length > 1. \n Consider formula(paste(x, collapse = " ")) instead.

    if (model == "no_interaction") {

      fmla_A <- as.formula(paste("A ~", z, "+", fmla))
      fmla_B <- as.formula(paste("B ~", z, "+", fmla))

      fA <- lm(fmla_A, data = data)
      fB <- lm(fmla_B, data = data)

      yhat_A <- predict(fA)
      yhat_B <- predict(fB)

      beta_A <- coef(fA)[z]
      beta_B <- coef(fB)[z]

      yhat1 <- yhat_A + beta_A - beta_A * z_vec
      yhat0 <- yhat_B - beta_B * z_vec
    }

    if (model == "interaction") {

      fmla_A <- as.formula(paste("A ~", fmla))
      fmla_B <- as.formula(paste("B ~", fmla))

      fA <- tryCatch(
        lm(fmla_A, data = data[z_vec == 1, ]),
        error = function(e) {
          stop("interaction model failed for z=1 subgroup: ", conditionMessage(e))
        },
        warning = function(w) {
          warning("interaction model warning for z=1 subgroup: ", conditionMessage(w))
          suppressWarnings(lm(fmla_A, data = data[z_vec == 1, ]))
        }
      )

      fB <- tryCatch(
        lm(fmla_B, data = data[z_vec == 0, ]),
        error = function(e) {
          stop("interaction model failed for z=0 subgroup: ", conditionMessage(e))
        },
        warning = function(w) {
          warning("interaction model warning for z=0 subgroup: ", conditionMessage(w))
          suppressWarnings(lm(fmla_B, data = data[z_vec == 0, ]))
        }
      )

      yhat1 <- predict(fA, newdata = data)
      yhat0 <- predict(fB, newdata = data)
    }

    yhat1 <- pmin(pmax(yhat1, 0), 1)
    yhat0 <- pmin(pmax(yhat0, 0), 1)

    # upper bound
    ub_num <- mean(yhat1 - yhat0)
    ub_den <- mean(1 - yhat0)

    ub_coef <- ub_num / ub_den

    res <- list(
      ub_coef = as.numeric(unlist(ub_coef)),
      ub_se = NA_real_,
      ci_lb = NA_real_,
      ci_ub = NA_real_,
      outcome = y,
      treatment = t,
      instrument = z,
      covariates = x,
      model = model,
      n = nrow(data)
    )

    class(res) <- "aprub"
    return(res)
  }

}
