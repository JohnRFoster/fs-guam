# df <- tar_read("model_data")
# df_density <- tar_read("density")

#' Calculate proportional take by removal method
#' @param df The data frame containing take, effort, method, property, and primary period data
#' @param df_density The data frame containing property-level density summaries
#' @return A list with event-level (primary period) proportional take by method and
#' property-level average take summaries
prop_take_by_method <- function(df, df_density) {
	by_event <- df |>
		fix_method_names() |>
		group_by(
			propertyID,
			agrp_prp_id,
			start_dates,
			end_dates,
			st_name,
			alws_agrprop_id,
			property,
			primary_period,
			property_area_km2,
			method
		) |>
		summarise(
			total_take = sum(take),
			total_effort = sum(effort),
			total_log_effort = sum(log(effort)),
			total_effort_per = sum(effort_per),
			total_log_effort_per = sum(log(effort_per)),
			total_trap_count = sum(trap_count),
			total_log_trap_count = sum(log(trap_count)),
			total_events = n()
		) |>
		left_join(df_density) |>
		ungroup() |>
		mutate(abundance_estimate = round(median * property_area_km2)) |>
		filter(abundance_estimate > 0) |>
		mutate(
			prop_take = total_take / abundance_estimate,
			density = median,
			method = stringr::str_replace(method, "Firearms", "Ground-shooting")
		)

	by_property <- by_event |>
		group_by(propertyID, st_name) |>
		summarise(
			mu_events = mean(total_events),
			mu_prop_take = mean(prop_take),
			mu_take = round(mean(total_take)),
			mu_abundance_estimate = round(mean(abundance_estimate)),
			mu_total_effort = mean(total_effort),
			mu_total_log_effort = mean(total_log_effort),
			mu_total_effort_per = mean(total_effort_per),
			mu_total_log_effort_per = mean(total_log_effort_per),
			mu_total_trap_count = mean(total_trap_count),
			mu_total_log_trap_count = mean(total_log_trap_count)
		) |>
		ungroup()

	list(
		by_event = by_event,
		by_property = by_property
	)
}
