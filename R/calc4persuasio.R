#' Calculate the effect of persuasion when information on Pr(y=1|z) and
#' optionally Pr(t=1|z) for each z=0,1 is available
#'
#' __calc4persuasio__ calculates the effect of persuasion when information on
#' Pr(y=1|z) and optionally Pr(t=1|z) for each z=0,1 is available. The inputs are
#' y1, y0, e1, and e0, corresponding to estimates of \eqn{P(y=1 \mid z=1)},
#' \eqn{P(y=1 \mid z=0)}, \eqn{P(t=1 \mid z=1)}, and \eqn{P(t=1 \mid z=0)}.
#'
#' The model requires \eqn{0 \le y0 \le y1 \le 1} and \eqn{y0 < 1}. With exposure
#' rates, it also requires \eqn{0 \le e0 < e1 \le 1} and
#' \eqn{y1 - y0 \le e1 - e0}; this last comparison allows for rounding (up to
#' 1e-10). Other inputs, or only one of e1 and e0, produce an error.
#'
#' If y1 = y0, the LPR is zero whenever it is well-defined. If y1 = y0 = 0 and no
#' exposure rates are given, the APR upper bound of 1 is not attained.
#'
#' The outputs of this command are the lower and upper bounds on the average
#' persuasion rate (APR) as well as the lower and upper bounds on the local
#' persuasion rate (LPR).
#'
#'
#' @param y1 mean outcome under z = 1
#' @param y0 mean outcome under z = 0
#' @param e1 (optional) mean treatment under z = 1
#' @param e0 (optional) mean treatment under z = 0
#'
#' @return An object of class \code{calc4persuasio}, a list containing:
#'   \item{apr}{numeric vector: lower and upper bound} \item{lpr}{numeric
#'   vector: lower and upper bound} \item{inputs}{input values} \item{case}{case
#'   identifier} \item{lpr_status}{\code{"defined"} if the inputs guarantee that
#'   the LPR is well-defined, \code{"conditional"} if they do not}
#'   \item{apr_ub_attained}{logical: \code{FALSE} if the APR upper bound is not
#'   attained}
#'
#' @references Sung Jae Jun and Sokbae Lee (2023). Identifying the Effect of
#'   Persuasion. _Journal of Political Economy_, 131(8).
#'   <doi:10.1086/724114>
#'
#'   Corrections: <https://github.com/persuasio/corrections-JunLee-JPE>
#'
#'
#' @examples
#' # Compute group means from the GKB dataset first
#' voteddem_all_0 <- mean(GKB$voteddem_all[GKB$post == 0], na.rm = TRUE)
#' voteddem_all_1 <- mean(GKB$voteddem_all[GKB$post == 1], na.rm = TRUE)
#'
#' readsome_0 <- mean(GKB$readsome[GKB$post == 0], na.rm = TRUE)
#' readsome_1 <- mean(GKB$readsome[GKB$post == 1], na.rm = TRUE)
#'
#' # Estimate bounds from summary statistics
#' calc4persuasio(
#'   y1 = voteddem_all_1,
#'   y0 = voteddem_all_0,
#'   e1 = readsome_1,
#'   e0 = readsome_0
#' )
#'
#' @export

calc4persuasio <- function(y1, y0, e1 = NULL, e0 = NULL) {

  # Input validation
  check01 <- function(x, name) {
    if (!is.numeric(x) || length(x) != 1 || !is.finite(x)) {
      stop(name, " must be a single finite number")
    }
    if (x < 0 || x > 1) {
      stop(name, " must be in [0,1]")
    }
  }

  if (is.null(e1) != is.null(e0)) {
    stop("supply both e1 and e0, or neither")
  }
  has_exposure <- !is.null(e1)

  check01(y1, "y1")
  check01(y0, "y0")
  if (y0 >= 1 || y1 < y0) {
    stop("the model requires y0 <= y1 and y0 < 1")
  }
  delta <- y1 - y0

  # APR lower bound
  apr_lb <- delta / (1 - y0)

  lpr_status <- "defined"
  apr_ub_attained <- TRUE

  if (has_exposure) {

    check01(e1, "e1")
    check01(e0, "e0")
    if (e0 >= e1) {
      stop("the model requires e0 < e1")
    }
    first_stage <- e1 - e0
    # Allow for floating-point rounding when the two differences are equal
    if (delta > first_stage + 1e-10) {
      stop("the model requires y1 - y0 <= e1 - e0")
    }
    first_stage <- max(first_stage, delta)

    # APR upper bound
    ub_num <- min(1, y1 + 1 - e1) - max(0, y0 - e0)
    ub_den <- 1 - max(0, y0 - e0)
    apr_ub <- ub_num / ub_den

    # LPR bounds; zero whenever well-defined if the effect is zero
    if (delta > 0) {
      lpr_lb <- max(apr_lb, delta / first_stage)
      lpr_ub <- delta / max(delta, first_stage - y0)
    } else {
      lpr_lb <- 0
      lpr_ub <- 0
      if (first_stage <= y0) lpr_status <- "conditional"
    }

    case <- "with exposure rates"

  } else {

    apr_ub <- 1

    lpr_lb <- apr_lb
    lpr_ub <- if (delta > 0) 1 else 0
    if (delta == 0) {
      if (y0 > 0) lpr_status <- "conditional" else apr_ub_attained <- FALSE
    }

    case <- "no exposure rates"
  }

  res <- list(
    apr = c(lower = as.numeric(apr_lb), upper = as.numeric(apr_ub)),
    lpr = c(lower = as.numeric(lpr_lb), upper = as.numeric(lpr_ub)),
    inputs = list(y1 = y1, y0 = y0, e1 = e1, e0 = e0),
    case = case,
    lpr_status = lpr_status,
    apr_ub_attained = apr_ub_attained
  )

  class(res) <- "calc4persuasio"
  return(res)
}
