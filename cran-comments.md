## R CMD check results

0 errors | 0 warnings | 2 notes

* This is an update of a package on CRAN (0.1.0). It corrects the upper bound on
  the local persuasion rate returned by `calc4persuasio()`, following the
  authors' corrections to the article on which the package is based:
  <https://github.com/persuasio/corrections-JunLee-JPE>.
* `calc4persuasio()` now returns an error for inputs that contradict the model.
  The list it returns has two additional elements; existing elements keep their
  names.

Checks were run on:

* macOS 26.6.2 (aarch64-apple-darwin20) using R 4.5.2

Both notes concern the local check environment: the current time could not be
verified, and the HTML manual was not validated because a recent version of HTML
Tidy was not available.
