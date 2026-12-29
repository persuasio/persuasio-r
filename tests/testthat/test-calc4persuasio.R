check_bounds <- function(inputs, apr, lpr) {
  res <- do.call(calc4persuasio, as.list(inputs))
  expect_equal(unname(res$apr), apr, tolerance = 1e-12)
  expect_equal(unname(res$lpr), lpr, tolerance = 1e-12)
}

test_that("calc4persuasio gives the corrected bounds with exposure rates", {
  check_bounds(c(.711, .660, .737, 0), c(.051 / .34, .314 / .34), c(.051 / .34, .051 / .077))
  check_bounds(c(.455, .435, .800, 0), c(.02 / .565, .22 / .565), c(.02 / .565, .02 / .365))
  check_bounds(c(.490, .410, .940, 0), c(.08 / .59, .14 / .59), c(.08 / .59, .08 / .53))
  check_bounds(c(.6, .3, .7, .2), c(3 / 7, 8 / 9), c(.6, 1))
  check_bounds(c(.7, .6, .6, .2), c(.25, 1), c(.25, 1))
  check_bounds(c(1, .3, 1, 0), c(1, 1), c(1, 1))
})

test_that("calc4persuasio reports a zero local rate when the effect is zero", {
  check_bounds(c(.2, .2, .8, .1), c(0, 1 / 3), c(0, 0))
  check_bounds(c(.6, .6, .6, .2), c(0, 1), c(0, 0))
  check_bounds(c(.2, .2), c(0, 1), c(0, 0))
  check_bounds(c(0, 0), c(0, 1), c(0, 0))
})

test_that("calc4persuasio works with outcome probabilities only", {
  check_bounds(c(.6, .3), c(3 / 7, 1), c(3 / 7, 1))
})

test_that("calc4persuasio allows for rounding when the differences are equal", {
  check_bounds(c(.8, .7, .3, .2), c(1 / 3, 1), c(1, 1))
  expect_error(calc4persuasio(.8, .7, .299999, .2), "y1 - y0 <= e1 - e0")
})

test_that("calc4persuasio rejects invalid inputs", {
  expect_error(calc4persuasio(.3, .6, .7, 0), "y0 <= y1")
  expect_error(calc4persuasio(.9, .1, .6, .2), "y1 - y0 <= e1 - e0")
  expect_error(calc4persuasio(1, 1, .7, .2), "y0 < 1")
  expect_error(calc4persuasio(.6, .3, .5, .5), "e0 < e1")
  expect_error(calc4persuasio(.6, .3, .2, .7), "e0 < e1")
  expect_error(calc4persuasio(1.1, .3, .9, 0), "must be in")
  expect_error(calc4persuasio(.6, .3, e1 = .7), "supply both")
  expect_error(calc4persuasio(NA, .3), "finite number")
})

test_that("calc4persuasio reports the boundary cases", {
  status <- function(...) unclass(calc4persuasio(...))[c("lpr_status", "apr_ub_attained")]
  expect_identical(status(.6, .3, .7, .2), list(lpr_status = "defined", apr_ub_attained = TRUE))
  expect_identical(status(.2, .2, .8, .1), list(lpr_status = "defined", apr_ub_attained = TRUE))
  expect_identical(status(.6, .6, .6, .2), list(lpr_status = "conditional", apr_ub_attained = TRUE))
  expect_identical(status(.6, .3), list(lpr_status = "defined", apr_ub_attained = TRUE))
  expect_identical(status(.2, .2), list(lpr_status = "conditional", apr_ub_attained = TRUE))
  expect_identical(status(0, 0), list(lpr_status = "defined", apr_ub_attained = FALSE))
})

test_that("print.calc4persuasio notes the boundary cases", {
  expect_output(print(calc4persuasio(.2, .2)), "zero whenever it is well-defined")
  expect_output(print(calc4persuasio(.2, .2)), "do not guarantee")
  expect_output(print(calc4persuasio(0, 0)), "not attained")
  out <- paste(capture.output(print(calc4persuasio(.6, .3, .7, .2))), collapse = " ")
  expect_no_match(out, "Note:")
})
