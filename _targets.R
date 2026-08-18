# Created by use_targets().
# Follow the comments below to fill in this target script.
# Then follow the manual to check and run the pipeline:
#   https://books.ropensci.org/targets/walkthrough.html#inspect-the-pipeline

# Load packages required to define the pipeline:
source("packages.R") |>
  suppressPackageStartupMessages()

# Run the R scripts in the R/ folder with your custom functions:
tar_source()
# tar_source("other_functions.R") # Source other scripts as needed.

# setup - for running the bootrstap analysis
setup_targets <- tar_plan(
  tar_target(
    name = bootstrap_parameters,
    command = list(n_ens = 1000, sim_days = 365 * 5, n_sim = 1000)
  )
)


# data files
data_file_targets <- tar_plan(
  tar_target(
    name = model_data_file,
    command = file.path(nfsdmp_predict_data, "guam_for_nimble-2026-06-23.csv"),
    format = "file"
  ),

  tar_target(
    name = density_file_property,
    command = file.path(
      data_store,
      "densityEstimates/US-territoriesByProperty-2026-08-17.csv"
    ),
    format = "file"
  ),

  tar_target(
    name = density_file_island,
    command = file.path(
      data_store,
      "densityEstimates/US-territoriesIslandWide-2026-08-17.csv"
    ),
    format = "file"
  ),

  tar_target(
    name = parameter_file,
    command = file.path(data_store, project, "posteriorSamples.rds"),
    format = "file"
  )
)

# ingest data
data_ingest_targets <- tar_plan(
  tar_target(
    name = model_data,
    command = read_csv(model_data_file)
  ),

  tar_target(
    name = density_property,
    command = read_csv(density_file_property) |> filter(st_name == "GUAM")
  ),

  tar_target(
    name = density_island,
    command = read_csv(density_file_island) |> filter(st_name == "GUAM")
  ),

  tar_target(
    name = parameter_samples,
    command = read_rds(parameter_file)
  ),

  tar_target(
    name = data_mis_property,
    command = data_prep_property(model_data, density_property)
  ),

  tar_target(
    name = data_mis_island,
    command = data_prep_island(density_island)
  )
)

# analysis
analysis_targets <- tar_plan(
  tar_target(
    name = bootstrap_mgmt_property,
    command = run_bootstrap(
      parameter_samples,
      data_mis_property,
      bootstrap_parameters
    )
  ),

  tar_target(
    name = bootstrap_mgmt_island,
    command = run_bootstrap(
      parameter_samples,
      data_mis_island,
      bootstrap_parameters
    )
  ),

  tar_target(
    name = realized_growth_property,
    command = calculate_realized_r(data_mis_property)
  ),

  tar_target(
    name = realized_growth_island,
    command = calculate_realized_r(data_mis_island)
  ),

  tar_target(
    name = mu_lambda_property,
    command = mean_growth(realized_growth_property)
  ),

  tar_target(
    name = mu_lambda_island,
    command = mean_growth(realized_growth_island)
  ),

  tar_target(
    name = actual_percent_take_property,
    command = prop_take_by_method(model_data, density_property)
  ),

  tar_target(
    name = catch_needed_primary_period_property,
    command = catch_needed_by_primary_period(realized_growth_property)
  ),

  tar_target(
    name = catch_needed_primary_period_island,
    command = catch_needed_by_primary_period(realized_growth_island)
  ),

  tar_target(
    name = catch_needed_property,
    command = catch_needed_property_avg(
      mu_lambda_property,
      actual_percent_take_property$by_property
    )
  )
)

# figures
figure_targets <- tar_plan()

# List targets ----
# comment/uncomment to include in tar_make() or tar_visnetwork()
list(
  setup_targets,
  data_file_targets,
  data_ingest_targets,
  analysis_targets
)
