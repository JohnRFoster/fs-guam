# Load required packages ----
# These are the R packages that are used in the targets pipeline

library(targets)
library(tarchetypes)
library(tibble)
library(dplyr)
library(tidyr)
library(readr)
library(stringr)
library(lubridate)

# file paths ----
data_store <- "../data-store"
nfsdmp_predict_data <- "../nfsdmp-predict/data"
project <- "US-territories/2026-06-25"
