# BikePatternsR Testing Report

## Running the tests

Install the testing packages once:

```r
install.packages(c("testthat", "png"))
```

Open the project in RStudio and run from the project root:

```r
source("tests/run_tests.R")
```

Alternatively, run `Rscript --vanilla tests/run_tests.R` in a terminal.
The test runner executes all test files in `tests/testthat/`.

## Testing methods and coverage

| Test file | Testing method | What is tested | Passed assertions |
|---|---|---|---:|
| `test-data-preparation.R` | Unit testing | Date sorting, category labels and duplicate handling | 13 |
| `test-data-properties.R` | Property-based testing | Row-order independence, rental totals and filtered data consistency | 49 |
| `test-plot-functions.R` | Unit and regression testing | Eight charts, filtered data, empty and single-day selections, and invalid inputs | 70 |
| `test-project-pipeline.R` | Integration and regression testing | All four project scripts, exported files, calculation accuracy and repeatability | 93 |
| `test-rental-statistics.R` | Unit testing | Mean, median, variance, missing values and invalid inputs | 14 |
| `test-weather-counts.R` | Unit and regression testing | Weather-group sizes and empty categories | 7 |
| `test-weather-summaries.R` | Unit testing | Grouped statistics for normal, single-day and empty groups | 5 |
| **Total** | | | **251** |

Static testing was performed by reviewing all six R source files. Manual acceptance testing covered the console output and visual inspection of all eleven generated PNGs.

## Test results

The suite ran successfully using R 4.6.1 and testthat 3.3.2.

- 23 test blocks and 251 passed assertions.
- 0 failures, 0 errors, 0 test warnings and 0 skipped tests.
- The prepared dataset contains 731 rows and 18 columns.
- All eight summary CSVs and eleven PNGs were generated successfully.
- Repeating the analysis produced identical numeric results.

## Learning resources

- [CS50R Week 6 — Testing Programs](https://cs50.harvard.edu/r/notes/6/)
- [testthat documentation](https://testthat.r-lib.org/)
- NHL Stenden, `Week 2.5 - testing.pdf` — testing pyramid, unit, integration and acceptance testing, property-based testing and static testing.
- NHL Stenden, `testing-adventure.html` — practical exercises on testing methods and expected results.