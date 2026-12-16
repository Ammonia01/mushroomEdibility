#' Required predictor columns
#'
#' The frozen random forest in this package was trained on seven morphological
#' variables. [predict_edibility()] reads these columns and ignores any other
#' columns in the input data frame.
#'
#' @return A character vector with the seven required column names.
#'
#' @examples
#' required_columns()
#'
#' @export
required_columns <- function() {
  c(
    "cap_diameter",
    "stem_height",
    "stem_width",
    "cap_shape",
    "cap_color",
    "gill_attachment",
    "gill_color"
  )
}

.model_cache <- new.env(parent = emptyenv())

.get_bundle <- function() {
  if (!is.null(.model_cache$bundle)) {
    return(.model_cache$bundle)
  }
  path <- system.file("extdata", "model.rds", package = "mushroomEdibility")
  if (!nzchar(path)) {
    stop("The bundled model could not be found. Reinstall mushroomEdibility.",
         call. = FALSE)
  }
  .model_cache$bundle <- readRDS(path)
  .model_cache$bundle
}

.normalise_column_names <- function(x) {
  x <- tolower(trimws(x))
  x <- gsub("-", "_", x, fixed = TRUE)
  x <- gsub(".", "_", x, fixed = TRUE)
  gsub(" ", "_", x, fixed = TRUE)
}

#' Predict mushroom edibility
#'
#' Applies the frozen random forest classifier to new observations and returns
#' the predicted edibility class: `"e"` for edible or `"p"` for poisonous.
#'
#' @param newdata A data frame with one row per mushroom. It must contain the
#'   seven columns returned by [required_columns()]. Column names are matched
#'   case-insensitively, and hyphens, dots and spaces are treated as
#'   underscores, so `"gill-attachment"` and `"gill.attachment"` are accepted
#'   for `gill_attachment`. Extra columns are ignored, which means a full
#'   record from the 20-variable Kaggle table can be supplied directly.
#' @param type A character string selecting the return value. The default
#'   `"class"` returns the predicted class, as required by the project
#'   specification. `"prob"` returns the predicted probability of the
#'   poisonous class.
#'
#' @return If `type = "class"`, a character vector of length `nrow(newdata)`
#'   with values `"e"` or `"p"`. If `type = "prob"`, a numeric vector of the
#'   same length with probabilities between 0 and 1.
#'
#' @details The classifier was trained on the Secondary Mushroom data set. It
#'   uses three numeric measurements (`cap_diameter`, `stem_height`,
#'   `stem_width`) and four categorical variables (`cap_shape`, `cap_color`,
#'   `gill_attachment`, `gill_color`). Missing categorical values are recoded
#'   to the `"Missing"` level seen during training. Numeric values must be
#'   complete and finite; missing measurements are reported as an error rather
#'   than silently imputed.
#'
#'   The bundled model is a random forest with 120 trees, `mtry = 2`,
#'   `sampsize = 2000` and `nodesize = 5`, trained on 60,923 records after
#'   duplicate removal. A record is labelled `"p"` when the predicted
#'   probability of the poisonous class is strictly greater than 0.5; a
#'   probability of exactly 0.5 is labelled `"e"`.
#'
#' @seealso [required_columns()], [example_input()]
#'
#' @examples
#' mushrooms <- example_input()
#' head(mushrooms)
#'
#' predicted <- predict_edibility(mushrooms)
#' predicted
#'
#' table(predicted = predicted, observed = mushrooms$class)
#'
#' # Probability of the poisonous class
#' predict_edibility(mushrooms, type = "prob")
#'
#' # Extra columns are ignored
#' predict_edibility(cbind(mushrooms, extra_column = seq_len(nrow(mushrooms))))
#'
#' @importFrom stats predict
#' @importFrom randomForest randomForest
#' @export
predict_edibility <- function(newdata, type = c("class", "prob")) {
  type <- match.arg(type)

  if (missing(newdata)) {
    stop("`newdata` is required: a data frame with the columns listed by ",
         "required_columns().", call. = FALSE)
  }
  if (!is.data.frame(newdata)) {
    newdata <- as.data.frame(newdata, stringsAsFactors = FALSE)
  }
  if (nrow(newdata) < 1L) {
    stop("`newdata` contains no rows.", call. = FALSE)
  }

  names(newdata) <- .normalise_column_names(names(newdata))
  if (anyDuplicated(names(newdata))) {
    stop("Column names are not unique after normalising case and hyphens.",
         call. = FALSE)
  }

  bundle <- .get_bundle()
  fields <- bundle$fields
  missing_cols <- setdiff(fields, names(newdata))
  if (length(missing_cols) > 0L) {
    stop("`newdata` is missing required column(s): ",
         paste(missing_cols, collapse = ", "),
         ". See required_columns() for the complete list.", call. = FALSE)
  }

  x <- newdata[fields]

  for (name in fields) {
    if (name %in% names(bundle$categories)) {
      value <- x[[name]]
      if (is.factor(value)) value <- as.character(value)
      if (!is.character(value)) value <- as.character(value)
      value <- trimws(value)
      value[is.na(value) | value == ""] <- "Missing"
      allowed <- bundle$categories[[name]]
      unknown <- setdiff(unique(value), allowed)
      if (length(unknown) > 0L) {
        stop("Unknown value(s) in `", name, "`: ",
             paste(unknown, collapse = ", "),
             ". Allowed values are: ", paste(allowed, collapse = ", "), ".",
             call. = FALSE)
      }
      x[[name]] <- factor(value, levels = allowed)
    } else {
      value <- x[[name]]
      if (is.factor(value)) value <- as.character(value)
      if (is.character(value)) {
        value <- trimws(value)
        converted <- suppressWarnings(as.numeric(value))
        bad <- is.na(converted) & !is.na(value) & value != ""
        if (any(bad)) {
          stop("Column `", name, "` must be numeric.", call. = FALSE)
        }
        value <- converted
      }
      if (!is.numeric(value) || any(!is.finite(value))) {
        stop("Column `", name, "` must contain finite numeric values with no ",
             "missing entries.", call. = FALSE)
      }
      x[[name]] <- as.numeric(value)
    }
  }

  score <- predict(bundle$fit, x, type = "prob")[, "p"]

  if (type == "prob") {
    return(as.numeric(score))
  }
  unname(ifelse(score > bundle$cutoff, "p", "e"))
}

#' Example mushroom records
#'
#' A small set of 20 records from the held-out portion of the Secondary
#' Mushroom data set. It contains the seven predictors needed by
#' [predict_edibility()] and the observed class label, and is intended for
#' examples and for testing the package functions.
#'
#' @return A data frame with 20 rows and 8 columns: `cap_diameter`,
#'   `stem_height`, `stem_width`, `cap_shape`, `cap_color`, `gill_attachment`,
#'   `gill_color`, and `class`.
#'
#' @seealso [predict_edibility()], [required_columns()]
#'
#' @examples
#' head(example_input())
#'
#' @importFrom utils read.csv
#' @export
example_input <- function() {
  path <- system.file("extdata", "example_mushrooms.csv",
                      package = "mushroomEdibility")
  if (!nzchar(path)) {
    stop("The bundled example data could not be found.",
         call. = FALSE)
  }
  read.csv(path, stringsAsFactors = FALSE)
}
