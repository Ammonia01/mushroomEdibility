#' Example mushroom records
#'
#' The 20 example records supplied with the package, also returned by
#' [example_input()]. The data frame contains the seven predictors required by
#' [predict_edibility()] and the observed class label.
#'
#' @format A data frame with 20 rows and 8 variables:
#' \describe{
#'   \item{cap_diameter}{Cap diameter in cm (numeric).}
#'   \item{stem_height}{Stem height in cm (numeric).}
#'   \item{stem_width}{Stem width in mm (numeric).}
#'   \item{cap_shape}{Cap shape code (character).}
#'   \item{cap_color}{Cap colour code (character).}
#'   \item{gill_attachment}{Gill attachment code (character).}
#'   \item{gill_color}{Gill colour code (character).}
#'   \item{class}{Observed edibility class, `"e"` or `"p"` (character).}
#' }
#' @source Secondary Mushroom data set, 61,069 simulated records of 173
#'   species (Wagner, 2020); <https://www.kaggle.com/datasets/dhinaharp/mushroom-dataset>.
#' @examples
#' data(example_mushrooms)
#' head(example_mushrooms)
"example_mushrooms"
