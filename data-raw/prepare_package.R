# Regenerate the files shipped in inst/extdata and man/figures from the
# teammate's frozen model.  Run from the FINAL directory:
#   Rscript mushroomEdibility/data-raw/prepare_package.R
#
# The ML artifacts are read-only inputs; this script never writes to them.

library(randomForest)
library(precrec)
library(ggplot2)
library(patchwork)

ml_dir <- "BIO215_Final_ML"
pkg_dir <- "mushroomEdibility"

primary <- read.csv(file.path(ml_dir, "MushroomDataset/primary_data.csv"),
                    sep = ";", na.strings = "", check.names = FALSE)
data_df <- read.csv(file.path(ml_dir, "MushroomDataset/secondary_data.csv"),
                    sep = ";", na.strings = "", check.names = FALSE)
clean_names <- function(x) gsub("-", "_", tolower(x), fixed = TRUE)
names(primary) <- clean_names(names(primary))
names(data_df) <- clean_names(names(data_df))

# Recreate the project's pre-processing and stratified 80/20 split (seed 123)
data_df$class <- factor(data_df$class, levels = c("e", "p"))
C <- setdiff(names(data_df), "class")
data_df$species_id <- rep(seq_len(nrow(primary)), each = 353)
data_df <- data_df[!duplicated(data_df[C]), ]

set.seed(123)
rows_by_class <- split(seq_len(nrow(data_df)), data_df$class)
train_index <- sort(unlist(lapply(rows_by_class, function(rows) {
  sample(rows, size = floor(0.8 * length(rows)), replace = FALSE)
}), use.names = FALSE))
test_df <- data_df[-train_index, ]

bundle <- readRDS(file.path(ml_dir, "final_row_artifacts/model.rds"))
source(file.path(ml_dir, "final_row_artifacts/predict_mushroom.R"))
x_test <- prepare_input(test_df, bundle$fields, bundle$categories)
score <- predict(bundle$fit, x_test, type = "prob")[, "p"]

# Example data: 20 complete held-out records (7 predictors + observed class)
set.seed(2026)
complete <- complete.cases(test_df[, bundle$fields])
cand <- test_df[complete, ]
toy <- cand[sort(sample(seq_len(nrow(cand)), 20)), c(bundle$fields, "class")]
write.csv(toy, file.path(pkg_dir, "inst/extdata/example_mushrooms.csv"),
          row.names = FALSE)
example_mushrooms <- toy
save(example_mushrooms,
     file = file.path(pkg_dir, "data/example_mushrooms.rda"),
     version = 2, compress = "xz")

# Performance figure
pos <- sum(test_df$class == "p")
neg <- sum(test_df$class == "e")
ord <- order(score, decreasing = TRUE)
lab <- test_df$class[ord] == "p"
tp <- cumsum(lab)
fp <- cumsum(!lab)
roc <- data.frame(fpr = c(0, fp / neg), tpr = c(0, tp / pos))
prc <- data.frame(recall = c(0, tp / pos),
                  precision = c(1, tp / pmax(tp + fp, 1)))
areas <- auc(evalmod(scores = score,
                     labels = as.integer(test_df$class == "p")))$aucs

p_roc <- ggplot(roc, aes(fpr, tpr)) +
  geom_line(colour = "#2C7FB8", linewidth = 0.7) +
  labs(title = "ROC", x = "False positive rate", y = "True positive rate") +
  theme_bw(base_size = 11)
p_prc <- ggplot(prc, aes(recall, precision)) +
  geom_line(colour = "#2C7FB8", linewidth = 0.7) +
  labs(title = "Precision-recall", x = "Recall", y = "Precision") +
  theme_bw(base_size = 11)
p <- (p_roc | p_prc) +
  plot_annotation(
    title = "Held-out performance of the frozen random forest",
    subtitle = sprintf("ROC AUC = %.4f   PRC AUC = %.4f   n = %d records",
                       areas[1], areas[2], nrow(test_df))
  )
ggsave(file.path(pkg_dir, "man/figures/performance.png"), p,
       width = 8.4, height = 4.2, dpi = 200)

# Feature-importance figure
imp <- randomForest::importance(bundle$fit, type = 2)
imp_df <- data.frame(feature = rownames(imp), MeanDecreaseGini = imp[, 1])
imp_df <- imp_df[order(-imp_df$MeanDecreaseGini), ]
p2 <- ggplot(imp_df, aes(x = reorder(feature, MeanDecreaseGini),
                         y = MeanDecreaseGini)) +
  geom_col(fill = "#2C7FB8") + coord_flip() +
  labs(x = NULL, y = "Mean decrease in Gini impurity",
       title = "Variable importance of the seven predictors") +
  theme_bw(base_size = 11)
ggsave(file.path(pkg_dir, "man/figures/feature_importance.png"), p2,
       width = 6.4, height = 4, dpi = 200)
