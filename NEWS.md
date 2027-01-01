# persuasio 0.1.1

* `calc4persuasio()` now uses the corrected upper bound on the local persuasion
  rate when exposure rates are supplied. It was always reported as 1; it can be
  smaller.
* `calc4persuasio()` reports a local persuasion rate of zero, whenever it is
  well-defined, when the effect is zero.
* `calc4persuasio()` returns an error if only one exposure rate is given, or if
  the inputs contradict the model. The latter can happen with sample estimates
  because of sampling error.
* `calc4persuasio()` also returns `lpr_status` and `apr_ub_attained`, which
  describe the boundary cases. The print method shows notes for these cases.
* Documentation clarified: `est = "yz"` gives bounds on the average persuasion
  rate only, and its upper bound of 1 is not always attained.
* These changes incorporate the corrections to Jun and Lee (2023):
  <https://github.com/persuasio/corrections-JunLee-JPE>. Estimates from
  `persuasio()` with `est = "apr"`, `"lpr"`, or `"yz"` are unchanged.
* Added missing-covariate checks in `aprlb()`, `aprub()`, and `lpr4ytz()`. Functions now stop with an informative error message rather than silently dropping observations with missing covariates.

# persuasio 0.1.0

* Initial CRAN submission.
* Provides functions for estimation and inference on average and local
  persuasion rates.
* Supports data scenarios with binary outcomes, treatments, and instruments,
  as well as cases where only the outcome and instrument are observed.
* Includes functions for calculating bounds from summary statistics.
* Includes the Gerber, Karlan, and Bergan example dataset.
