#' Rename take methods for plotting
#' @param df The data frame containing a `method` column with raw method names
#' @return The data frame with method names formatted for plotting
fix_method_names <- function(df) {
	df |>
		mutate(
			method = if_else(method == "FIREARMS", "Ground-shooting", method),
			method = if_else(method == "FIXED WING", "Fixed wing", method),
			method = if_else(method == "HELICOPTER", "Helicopter", method),
			method = if_else(method == "SNARE", "Snare", method),
			method = if_else(method == "TRAPS", "Trap", method)
		)
}


#' Summarize take and effort for model data
#' @param df The data frame containing take, effort, property, and primary period data
#' @return A data frame summarized by property and primary period with total take,
#' total effort, event count, and take density
make_model_data <- function(df) {
	df |>
		group_by(
			propertyID,
			agrp_prp_id,
			start_dates,
			end_dates,
			st_name,
			alws_agrprop_id,
			property,
			primary_period,
			property_area_km2
		) |>
		summarise(
			total_take = sum(take),
			total_effort_per = sum(effort_per),
			n_events = n()
		) |>
		ungroup() |>
		mutate(take_density = total_take / property_area_km2)
}

#' Summarize methods used by property and primary period
#' @param df The data frame containing property, primary period, and method data
#' @return A data frame with one row per property and primary period and a comma-separated `methods_used` column
make_methods_used <- function(df) {
	df |>
		select(propertyID, primary_period, method) |>
		distinct() |>
		pivot_wider(names_from = method, values_from = method) |>
		unite(method, -c(propertyID, primary_period), sep = ", ", na.rm = TRUE) |>
		rename(methods_used = method)
}

# prepare data for analysis and plotting
# df <- tar_read("model_data")
# df_density <- tar_read("density")

#' Prepare property-level data for analysis and plotting
#' @param df The data frame containing take, effort, property, and primary period data
#' @param df_density The data frame containing property-level density summaries to join to `df`
#' @return A property-level data frame with take, density, abundance, event count, and methods used by year
data_prep_property <- function(df, df_density) {
	tmp <- df |>
		filter(st_name == "GUAM") |>
		fix_method_names() |>
		make_model_data() |>
		select(-take_density)

	df_methods <- make_methods_used(df)

	tmp |>
		left_join(df_density) |>
		left_join(df_methods) |>
		mutate(
			year = year(end_dates),
			abundance_estimate = round(median * property_area_km2)
		) |>
		rename(
			density_estimate = median,
			density_quantile_0.05 = lower,
			density_quantile_0.95 = upper
		) |>
		select(
			propertyID,
			end_dates,
			`year`,
			st_name,
			property_area_km2,
			total_take,
			take_density,
			density_estimate,
			abundance_estimate,
			n_events,
			methods_used
		)
}

#' Prepare island-level data for analysis and plotting
#' @param df The data frame containing island-level density and take density summaries
#' @return An island-level data frame with take, proportional take, density, abundance, area, and methods used by year
data_prep_island <- function(df) {
	df |>
		mutate(
			propertyID = "GUAM", # work with other functions that expect a propertyID
			year = year(end_dates),
			abundance_estimate = round(median * area_surveyed),
			total_take = take_density * area_surveyed,
			prop_take = total_take / abundance_estimate,
			property_area_km2 = 544, # area of Guam in km2
			methods_used = "All methods" # work with other functions that expect a methods_used column
		) |>
		rename(
			density_estimate = median,
			density_quantile_0.05 = lower,
			density_quantile_0.95 = upper
		) |>
		select(
			propertyID,
			st_name,
			end_dates,
			year,
			area_surveyed,
			total_take,
			prop_take,
			take_density,
			density_estimate,
			abundance_estimate,
			property_area_km2,
			methods_used
		)
}
