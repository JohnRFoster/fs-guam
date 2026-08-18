#' Calculate realized population growth rates between primary periods
#' @param df The data frame containing abundance estimates, take, and primary period intervals adjusted by time minus 1
#' @return The data frame with columns for growth between estimates, growth rate per primary period
calculate_lambda <- function(df) {
	df |>
		mutate(
			Z = N_m1 - take_m1,
			# this case only applies for the "Island wide" analysis
			# because it combines data across properties and if a single property
			# in a PP goes extinct, and the next PP is a different property,
			# then the next PP will have a Z of 0. This is not a problem for
			# the property-level analysis because if a property goes extinct,
			# it is removed from the analysis.
			Z = if_else(Z == 0, 1, Z),
			lambda_star = abundance_estimate / Z,
			lambda = lambda_star^(1 / delta_pp)
		) |>
		filter(!is.nan(lambda))
}

#' Calculate realized population growth rates for properties with multiple estimates
#' @param df The data frame containing abundance estimates, take, property, state, area, and primary period dates
#' @return A data frame with realized growth rates between consecutive primary periods for each property
calculate_realized_r <- function(df) {
	all_pp <- make_all_timesteps(df)

	# only keep properties with more than one estimate
	p2 <- df |>
		count(propertyID) |>
		filter(n > 1) |>
		pull(propertyID)

	data_for_growth <- create_data_growth(df, all_pp, p2)

	calculate_lambda(data_for_growth)
}

#' Calculate mean population growth rates by property
#' @param df The data frame containing realized growth rates for each property and primary period
#' @return A data frame with the mean growth rates
mean_growth <- function(df) {
	df |>
		mutate(annual_lambda = lambda^13) |>
		group_by(propertyID, st_name) |>
		summarise(
			n = n(),
			mean_28day_lambda = mean(lambda)
		) |>
		ungroup()
}
