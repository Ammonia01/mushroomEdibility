# data-raw

This folder documents how the package data and figures were produced from the
project's machine-learning hand-off.

## Inputs

The script must be run from the `FINAL/` directory of the project, where the
sibling folder `BIO215_Final_ML/` contains:

- `MushroomDataset/primary_data.csv` and `MushroomDataset/secondary_data.csv`
- `final_row_artifacts/model.rds` (the frozen model from the modelling team)
- `final_row_artifacts/predict_mushroom.R` (its preprocessing helper)

The script reads these files but never writes to them.

## Dependencies

R (>= 3.5.0) with `randomForest`, `precrec`, `ggplot2` and `patchwork`.

## What it produces

- `inst/extdata/example_mushrooms.csv` (20 complete held-out records)
- `data/example_mushrooms.rda` (the same records as a lazy data set)
- `man/figures/performance.png` (ROC and precision-recall curves)
- `man/figures/feature_importance.png` (Gini variable importance)

## Run

From the `FINAL/` directory:

```sh
Rscript mushroomEdibility/data-raw/prepare_package.R
```

The script is intentionally not part of the installed package (it is listed in
`.Rbuildignore`).
