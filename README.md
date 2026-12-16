
# mushroomEdibility

`mushroomEdibility` packages the frozen random forest classifier built
for the BIO215 capstone project. It answers one question: given the
morphological traits of a mushroom, is it edible (`"e"`) or poisonous
(`"p"`)?

The package bundles the fitted model, the factor levels seen during
training and a small example data set, so predictions are reproducible
without any local files.

## Installation

``` r
# install.packages("remotes")
remotes::install_github("Ammonia01/mushroomEdibility")
```

## Quick start

``` r
library(mushroomEdibility)

mushrooms <- example_input()
head(mushrooms)
#>   cap_diameter stem_height stem_width cap_shape cap_color gill_attachment
#> 1         7.62        8.19      15.52         p         n               e
#> 2        12.33       11.29      16.69         f         n               e
#> 3         5.77       11.88      12.99         c         n               e
#> 4         2.28        2.73       7.12         f         w               d
#> 5         3.84        4.59       3.41         b         n               x
#> 6         0.69        5.02       1.03         x         o               d
#>   gill_color class
#> 1          w     p
#> 2          w     p
#> 3          w     e
#> 4          w     p
#> 5          w     e
#> 6          o     p

predicted <- predict_edibility(mushrooms)
predicted
#>  [1] "p" "p" "e" "p" "e" "p" "e" "e" "e" "e" "e" "p" "p" "p" "p" "p" "p" "p" "p"
#> [20] "e"
```

The example data include the observed class label, which makes the
output easy to check:

``` r
table(predicted = predicted, observed = mushrooms$class)
#>          observed
#> predicted  e  p
#>         e  8  0
#>         p  0 12
```

The underlying probability of the poisonous class is available with
`type = "prob"`:

``` r
head(predict_edibility(mushrooms, type = "prob"))
#> [1] 0.94166667 0.75833333 0.05833333 0.77500000 0.18333333 0.94166667
```

## Input

`predict_edibility()` requires a data frame with one row per mushroom
and the seven columns below. Column names are matched case-insensitively
and hyphens, dots and spaces are treated as underscores, so
`gill-attachment`, `gill.attachment` and `Gill Attachment` all work.
Extra columns, such as the full 20-variable record from the original
data set, are ignored.

| Column | Type | Description |
|:---|:---|:---|
| `cap_diameter` | numeric | cap diameter, cm |
| `stem_height` | numeric | stem height, cm |
| `stem_width` | numeric | stem width, mm |
| `cap_shape` | character | bell `b`, conical `c`, convex `x`, flat `f`, sunken `s`, spherical `p`, other `o` |
| `cap_color` | character | brown `n`, buff `b`, gray `g`, green `r`, pink `p`, purple `u`, red `e`, white `w`, yellow `y`, blue `l`, orange `o`, black `k` |
| `gill_attachment` | character | adnate `a`, adnexed `x`, decurrent `d`, free `e`, sinuate `s`, pores `p`, none `f` |
| `gill_color` | character | same coding as `cap_color`, plus `f` for none |

Missing categorical values (or empty strings) are recoded to the
`"Missing"` level seen during training. The three numeric measurements
must be complete and finite; a missing measurement is reported as an
error rather than silently imputed. Missing columns produce an
informative error listing the missing names.

## Output

By default `predict_edibility()` returns one class label per row, `"e"`
or `"p"`. This satisfies the project specification, which requires
classified outcomes rather than class probabilities. Passing
`type = "prob"` returns the predicted probability of the poisonous class
instead.

## Model

The shipped model is a random forest with 120 trees, `mtry = 2`,
`sampsize = 2000`, `nodesize = 5` and a decision threshold of 0.5. It
was trained on 60,923 records of the Secondary Mushroom data set, after
removing 146 duplicated feature vectors, using a stratified 80/20 split
with seed 123. Only seven of the twenty available variables are used, as
listed above.

The model is frozen at the point of hand-off from the modelling
component of the project. The package does not retrain it;
`inst/extdata/model.rds` is the exact object used to produce the
performance figures below. The same frozen model is served by the
project’s Shiny application at
<https://haoqiqian-24.shinyapps.io/mushroom-explorer-bio215/>; the
out-of-bag confusion matrix and the seven input variables displayed
there match the bundled model.

## Model performance

The figures are for the held-out 20% of records (n = 12,186), using the
same split and threshold as the project report.

``` r
knitr::kable(
  data.frame(
    Metric = c("AUROC", "AUPRC", "Accuracy", "Precision", "Recall", "False positive rate"),
    Value = c("0.9983", "0.9986", "0.9833", "0.9808", "0.9893", "0.0241")
  ),
  col.names = c("Metric", "Value"),
  align = c("l", "r")
)
```

| Metric              |  Value |
|:--------------------|-------:|
| AUROC               | 0.9983 |
| AUPRC               | 0.9986 |
| Accuracy            | 0.9833 |
| Precision           | 0.9808 |
| Recall              | 0.9893 |
| False positive rate | 0.0241 |

``` r
knitr::kable(
  data.frame(
    Actual = c("e", "p"),
    Predicted_e = c(5306, 72),
    Predicted_p = c(131, 6677)
  ),
  col.names = c("Actual class", "Predicted e", "Predicted p"),
  align = c("l", "r", "r")
)
```

| Actual class | Predicted e | Predicted p |
|:-------------|------------:|------------:|
| e            |        5306 |         131 |
| p            |          72 |        6677 |

![](man/figures/performance.png)

The random forest relies most on stem width, gill attachment and cap
colour, as shown by the mean decrease in Gini impurity (below). The gap
between the three leading variables and the remaining predictors is
modest, and the three numeric measurements still contribute, so the
model uses information from more than one trait.

![](man/figures/feature_importance.png)

## Package contents

- `predict_edibility()`: exported prediction function (main entry
  point).
- `required_columns()`: names of the seven required predictors.
- `example_input()`: returns the 20-record example data frame.
- `example_mushrooms`: the same 20 records as a lazy-loaded data set.
- `inst/extdata/model.rds`: the frozen model bundle.
- `tests/testthat/`: unit tests covering return type, accuracy,
  column-name handling and error messages.

## Data

The model was trained on the Secondary Mushroom data set: 61,069
simulated mushrooms from 173 species (353 per species), described by 20
morphological variables. Each record is labelled edible (`e`) or
poisonous (`p`); species whose edibility is unknown are grouped with the
poisonous class.

- Kaggle: <https://www.kaggle.com/datasets/dhinaharp/mushroom-dataset>
- Original data description: Wagner, D., Heider, D., & Hattab, G.
  (2021), Mushroom data creation, curation, and simulation to support
  classification tasks, Scientific Reports, 11, 8134; based on
  Schlimmer, J. (1987), Mushroom Data Set, UCI Machine Learning
  Repository.

## Notes

The evaluation split is at record level, so the same species can occur
in both the training and the test set. This is the split used by the
project’s modelling component. The package therefore reproduces the
project’s model faithfully rather than claiming field-level
identification accuracy. As a consequence, the reported test
performance characterises new records from species represented in
training, not unfamiliar species. The package is intended for
educational and methodological use; it must not be used for real-world
mushroom identification or for decisions about consumption.

## Licence

Package code: MIT (see `LICENSE.md`). The data set remains subject to
the terms of its original distribution.
