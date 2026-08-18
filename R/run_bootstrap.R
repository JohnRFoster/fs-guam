# for testing
# df_params <- tar_read("parameter_samples")
# df_data <- tar_read("data_mis")
# bootstrap_parameters <- tar_read("bootstrap_parameters")

#' Run bootstrap simulations of population density with and without management
#' @param df_params The data frame containing posterior samples of demographic parameters
#' @param df_data The data frame containing abundance, density, property, and management data
#' @param bootstrap_parameters A list containing bootstrap settings for ensemble size,
#' simulation duration, and number of simulations
#' @return A data frame comparing simulated density changes with and without management
run_bootstrap <- function(
	df_params,
	df_data,
	bootstrap_parameters
) {
	n_ens <- bootstrap_parameters$n_ens
	sim_days <- bootstrap_parameters$sim_days
	n_sim <- bootstrap_parameters$n_sim

	# get random sample of parameters
	set.seed(803)
	dem <- df_params[sample.int(nrow(df_params), n_ens, replace = TRUE), ]
	phi <- dem$phi_mu # survival
	zeta <- 28 * exp(dem$log_nu) / 365 # per capita growth rate
	r <- phi + zeta / 2 # finite rate of increase

	all_out <- tibble()
	counter <- 1
	while (counter < n_sim) {
		i <- sample.int(nrow(df_data), 1)

		tmp_start <- df_data |>
			slice(i) |>
			select(
				propertyID,
				property_area_km2,
				abundance_estimate,
				end_dates,
				year,
				st_name,
				property_area_km2
			)

		start_date <- tmp_start$end_dates
		property <- tmp_start$propertyID
		area <- tmp_start$property_area_km2

		date_seq <- seq.Date(start_date, to = start_date + sim_days, by = "4 weeks")
		n_1 <- tmp_start$abundance_estimate

		k_dens <- 30 # carrying capacity as a density
		K <- round(k_dens * area) # carrying capacity as abundance

		if (n_1 == 0 || n_1 > K) {
			next
		}

		tmp_compare <- df_data |>
			filter(propertyID %in% property, end_dates %in% date_seq) |>
			select(
				propertyID,
				property_area_km2,
				abundance_estimate,
				methods_used,
				end_dates,
				year,
				st_name
			)

		timestep_df <- tibble(
			start_date = start_date,
			end_dates = date_seq
		) |>
			filter(end_dates <= max(tmp_compare$end_dates)) |>
			mutate(
				delta_time = as.numeric(end_dates - start_date),
				year = year(end_dates)
			)

		n_time <- nrow(timestep_df)

		if (n_time == 1) {
			next
		}

		process_model <- function(n_init, r, K, n_time, n_ens) {
			N <- matrix(NA, n_ens, n_time)
			N[, 1] <- n_init

			for (j in 2:n_time) {
				nm1 <- N[, j - 1]

				lambda <- nm1 + (r - 1) * nm1 * (1 - nm1 / K)
				lambda <- pmax(0, lambda)

				if (any(is.na(lambda))) {
					print(i)
					stop()
				}

				N[, j] <- rpois(n_ens, lambda)
			}
			apply(N, 2, median)
		}

		n_init <- pmin(K, rpois(n_ens, n_1))
		N <- process_model(n_init, r, K, n_time, n_ens)

		timestep_df$abundanceNoMgmt <- N

		out <- left_join(tmp_compare, timestep_df, by = c("end_dates", "year")) |>
			filter(delta_time > 0) |>
			mutate(
				simID = counter,
				density_estimate = abundance_estimate / area,
				densityNoMgmt_estimate = abundanceNoMgmt / area,
				area = area,
				K = K,
				D1 = n_1 / area,
				density_cat = if_else(D1 < 1, "Low", "Very high"),
				density_cat = if_else(D1 >= 1 & D1 < 3, "Medium", density_cat),
				density_cat = if_else(D1 >= 3 & D1 < 5, "High", density_cat),
				density_cat = factor(
					density_cat,
					levels = c("Low", "Medium", "High", "Very high")
				)
			)
		all_out <- bind_rows(all_out, out)

		counter <- counter + 1

		if (counter %% 1000 == 0) message(counter / n_sim * 100, "%")
	}

	cols_needed <- c(
		"simID",
		"delta_time",
		"st_name",
		"D1",
		"density_cat",
		"propertyID",
		"property_area_km2",
		"methods_used"
	)

	with_mgmt <- all_out |>
		select(
			all_of(cols_needed),
			density_estimate
		) |>
		mutate(
			mgmt = "With",
			delta_density = density_estimate - D1,
			percent_change = delta_density / D1 * 100
		)

	without_mgmt <- all_out |>
		select(
			all_of(cols_needed),
			densityNoMgmt_estimate
		) |>
		rename(density_estimate = densityNoMgmt_estimate) |>
		mutate(
			mgmt = "Without",
			delta_density = density_estimate - D1,
			percent_change = delta_density / D1 * 100
		)

	bind_rows(with_mgmt, without_mgmt)
}
