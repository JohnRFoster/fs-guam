# fs-guam

Analysis workflow for estimating Guam feral swine population metrics and
evaluating management effects. The project uses a `targets` pipeline to prepare
property-level and island-level data, estimate realized growth rates, summarize
actual removal pressure, run management/no-management bootstrap simulations, and
calculate the number of animals that would need to be removed to meet different
management goals.

## Workflow

The pipeline is defined in `_targets.R` and sources all functions in `R/` with
`tar_source()`. The main stages are:

- **Setup**: define bootstrap settings (`n_ens`, `sim_days`, and `n_sim`).
- **Data files**: locate model input data, density estimates, and posterior
	parameter samples.
- **Data ingest**: read input files and prepare property-level and island-level
	analysis data.
- **Analysis**: run bootstrap simulations, calculate realized growth rates,
	summarize proportional take, and estimate catch needed for management goals.
- **Figures**: plot results - TODO

## Island-Wide Analysis

The island-wide analysis is currently intended for visualization purposes only.
The underlying model is fit to properties individually, so the island-wide
results are a naive aggregation of property-level data and outputs rather than a
separate model fit at the island scale. These summaries can be useful for
displaying broad patterns across Guam, but they should not be interpreted as a
formal island-wide population model.

## Data Inputs

The workflow expects input files in directories adjacent to this repository.
These data are outputs from other projects.
The paths are set in `packages.R`

Update the path variables in `packages.R` if the data are stored somewhere else.

## Requirements

Required R packages are loaded in `packages.R`:

- `targets`
- `tarchetypes`
- `tibble`
- `dplyr`
- `tidyr`
- `readr`
- `stringr`
- `lubridate`

Install any missing packages before running the pipeline.

## Running the Pipeline

From the project root, run:

```r
targets::tar_make()
```

Useful targets commands:

```r
targets::tar_visnetwork()
targets::tar_manifest()
targets::tar_read(data_mis_property)
targets::tar_read(bootstrap_mgmt_property)
```

The `_targets/` directory stores pipeline metadata and generated target objects.
Currently being ignored but git.

## Main Outputs

Key targets produced by the workflow include:

- `data_mis_property`: property-level data prepared for analysis.
- `data_mis_island`: island-level data prepared for analysis.
- `bootstrap_mgmt_property`: property-level simulated density changes with and
	without management.
- `bootstrap_mgmt_island`: island-level simulated density changes with and
	without management.
- `realized_growth_property` and `realized_growth_island`: realized population
	growth estimates between primary periods.
- `mu_lambda_property` and `mu_lambda_island`: mean growth-rate summaries.
- `actual_percent_take_property`: proportional take summaries by method.
- `catch_needed_primary_period_property` and
	`catch_needed_primary_period_island`: catch needed for each primary period.
- `catch_needed_property`: average property-level catch needed for management
	goals.

## Code Organization

- `R/data_processing.R`: data cleaning and preparation for property-level and
	island-level analyses.
- `R/prop_take_by_method.R`: proportional take summaries by removal method.
- `R/growth_rates.R`: realized growth-rate calculations.
- `R/catch.R`: catch-needed calculations for management goals.
- `R/run_bootstrap.R`: bootstrap simulations comparing density with and without
	management.
- `R/utils.R`: helper functions for primary-period timesteps and lagged growth
	data.
- `packages.R`: package loading and input path configuration.
- `_targets.R`: pipeline definition.

## License

This project is released under the CC0 1.0 Universal license. See `LICENSE` for
details.
