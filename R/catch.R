# mu_lambda <- tar_read("mu_lambda")
# ls_actual <- tar_read("actual_percent_take")
# percent_take_event <- ls_actual$by_event
# percent_take_property <- ls_actual$by_property
# model_data <- tar_read("model_data")

#' Calculate the number of individuals that need to be removed to accomplish a given goal
#' (e.g., maintain, reduce by 25%, reduce by 50%, reduce by 75%, eradicate)
#' @param N The current population size (abundance estimate)
#' @param lambda The realized growth rate of the population
#' @param goal The management goal (e.g., 0 for maintenance, -0.25 for 25% reduction, -0.5 for 50% reduction, -0.75 for 75% reduction, -1 for eradication)
#' @return The number of individuals that need to be removed to achieve the goal
catch <- function(N, lambda, goal) {
	# minimum of zero, can occur if the population is declining and the goal
	# is to maintain or reduce the population
	pmax(0, round(N * (1 - ((goal + 1) / lambda))))
}

#' Add columns to a data frame for the number of individuals that need
#' to be removed to accomplish various management goals
#' @param df The data frame containing the population data
#' @param N_column The column in the data frame representing the current population size (abundance estimate)
#' @param lambda_column The column in the data frame representing the realized growth rate of the population
#' @return The data frame with additional columns for catch needed to achieve various management goals
mutate_catch <- function(df, N_column, lambda_column) {
	df |>
		mutate(
			# the number of individuals that need to be removed to maintain the population
			catch_maintenance = catch(
				N = {{ N_column }},
				lambda = {{ lambda_column }},
				goal = 0
			),

			# the number of individuals that need to be removed to reduce the population by 25%
			catch_quarter = catch(
				N = {{ N_column }},
				lambda = {{ lambda_column }},
				goal = -0.25
			),

			# the number of individuals that need to be removed to reduce the population by 50%
			catch_half = catch(
				N = {{ N_column }},
				lambda = {{ lambda_column }},
				goal = -0.5
			),

			# the number of individuals that need to be removed to reduce the population by 75%
			catch_three_quarters = catch(
				N = {{ N_column }},
				lambda = {{ lambda_column }},
				goal = -0.75
			),

			# the number of individuals that need to be removed to eradicate the population
			catch_eradicate = catch(
				N = {{ N_column }},
				lambda = {{ lambda_column }},
				goal = -1
			),

			# make sure that the catch needed to eradicate is equal to the abundance estimate
			math_check = catch_eradicate == {{ N_column }},
			actual_catch_category = case_when(
				total_take < catch_maintenance ~ "Below maintenance",
				total_take >= catch_maintenance &
					total_take < catch_quarter ~ "0-25% reduction",
				total_take >= catch_quarter &
					total_take < catch_half ~ "25-50% reduction",
				total_take >= catch_half &
					total_take < catch_three_quarters ~ "50-75% reduction",
				total_take >= catch_three_quarters &
					total_take < catch_eradicate ~ "75-100% reduction",
				total_take >= catch_eradicate ~ "At eradication"
			),
			actual_catch_category = factor(
				actual_catch_category,
				levels = c(
					"Below maintenance",
					"0-25% reduction",
					"25-50% reduction",
					"50-75% reduction",
					"75-100% reduction",
					"At eradication"
				)
			)
		)
}

#' Calculate the number of individuals that need to be removed to accomplish a given goal
#' for each primary period (i.e. timestep) in the data frame
catch_needed_by_primary_period <- function(realized_growth) {
	df_catch <- realized_growth |>
		filter(abundance_estimate > 0) |>
		mutate_catch(abundance_estimate, lambda) |>
		select(
			propertyID,
			end_dates,
			abundance_estimate,
			total_take,
			catch_maintenance,
			catch_quarter,
			catch_half,
			catch_three_quarters,
			catch_eradicate,
			actual_catch_category,
			math_check
		)

	assertthat::assert_that(
		all(df_catch$math_check),
		msg = "Catch needed to eradicate is not equal to abundance estimate"
	)
	df_catch |>
		select(-math_check)
}

#' Calculate the average number of individuals that need to be removed to accomplish a given goal
#' across all primary periods (i.e. timesteps) for each property in the data frame
#' uses the mean realized growth rate for each property
catch_needed_property_avg <- function(mu_lambda, percent_take_property) {
	df_catch <- left_join(mu_lambda, percent_take_property) |>
		mutate(total_take = mu_take) |>
		mutate_catch(mu_abundance_estimate, mean_28day_lambda) |>
		select(
			propertyID,
			st_name,
			mu_abundance_estimate,
			mu_prop_take,
			catch_maintenance,
			catch_quarter,
			catch_half,
			catch_three_quarters,
			catch_eradicate,
			actual_catch_category,
			math_check
		)

	assertthat::assert_that(
		all(df_catch$math_check),
		msg = "Catch needed to eradicate is not equal to abundance estimate"
	)
	df_catch |>
		select(-math_check)
}
