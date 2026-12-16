#' mushroomEdibility: Predict Mushroom Edibility from Morphological Traits
#'
#' @description
#' `mushroomEdibility` wraps the frozen random forest classifier built for the
#' BIO215 capstone project. It predicts whether a mushroom is edible (`"e"`)
#' or poisonous (`"p"`) from seven morphological variables. The package
#' contains the fitted model, the factor levels seen during training, and a
#' small example data set, so predictions are reproducible without any
#' external files.
#'
#' @details
#' The main entry point is [predict_edibility()]. Use [required_columns()] to
#' check the predictor names expected by the model and [example_input()] to
#' obtain a small test data set.
#'
#' @author Jihao Shi \email{Jihao.Shi21@student.xjtlu.edu.cn}
#' @keywords internal
"_PACKAGE"
