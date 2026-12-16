test_that("required_columns() returns the seven expected names", {
  expect_identical(
    required_columns(),
    c("cap_diameter", "stem_height", "stem_width", "cap_shape",
      "cap_color", "gill_attachment", "gill_color")
  )
})

test_that("example_input() returns a usable toy data frame", {
  mushrooms <- example_input()
  expect_s3_class(mushrooms, "data.frame")
  expect_equal(nrow(mushrooms), 20L)
  expect_true(all(required_columns() %in% names(mushrooms)))
  expect_true("class" %in% names(mushrooms))
})

test_that("predict_edibility() returns class labels", {
  mushrooms <- example_input()
  predicted <- predict_edibility(mushrooms)

  expect_type(predicted, "character")
  expect_length(predicted, nrow(mushrooms))
  expect_true(all(predicted %in% c("e", "p")))
  expect_gte(mean(predicted == mushrooms$class), 0.8)
})

test_that("predict_edibility() can return probabilities", {
  mushrooms <- example_input()
  prob <- predict_edibility(mushrooms, type = "prob")

  expect_type(prob, "double")
  expect_length(prob, nrow(mushrooms))
  expect_true(all(prob >= 0 & prob <= 1))
  expect_identical(
    predict_edibility(mushrooms),
    ifelse(prob > 0.5, "p", "e")
  )
})

test_that("column-name normalisation and extra columns work", {
  mushrooms <- example_input()
  reference <- predict_edibility(mushrooms)

  renamed <- mushrooms
  names(renamed)[1] <- "Cap-Diameter"
  renamed$extra <- seq_len(nrow(renamed))
  expect_identical(predict_edibility(renamed), reference)

  dotted <- mushrooms
  names(dotted) <- gsub("_", ".", names(dotted))
  expect_identical(predict_edibility(dotted), reference)
})

test_that("invalid input gives informative errors", {
  mushrooms <- example_input()

  expect_error(predict_edibility(mushrooms[, -1]),
               "missing required column")
  expect_error(predict_edibility(mushrooms[0, ]),
               "contains no rows")

  bad_category <- mushrooms
  bad_category$cap_shape[1] <- "not-a-shape"
  expect_error(predict_edibility(bad_category), "Unknown value")

  bad_numeric <- mushrooms
  bad_numeric$cap_diameter[1] <- NA_real_
  expect_error(predict_edibility(bad_numeric), "finite numeric")

  expect_error(predict_edibility())
})

test_that("required_columns() matches the bundled model", {
  expect_setequal(required_columns(), mushroomEdibility:::.get_bundle()$fields)
})
