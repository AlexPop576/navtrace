# NAVTRACE block 7b: threshold sensitivity
# Question: does the verdict change if one pre-registered threshold is changed?

# Step 1: run the main script, so its results are in memory
source("statistics/statistics.R")
verdict

# Step 2: keep the control (placebo) values of every track
placebo_list <- vector("list", n)
for (j in 1:n) {
  text_values <- passes_ok$placebo_values[passes_ok$track == tracks[j]]
  values <- as.numeric(unlist(strsplit(text_values, " ")))
  placebo_list[[j]] <- values[!is.na(values)]
}
names(placebo_list) <- tracks
placebo_list

# Step 3: steps 7 and 8 as a function of the three thresholds
verdict_for <- function(pct = 0.95, min_n = 5, median_rule = 0.20, min_above = 6) {
  threshold <- numeric(n)
  for (j in 1:n) {
    threshold[j] <- quantile(abs(placebo_list[[j]]), pct)
  }
  eligible <- placebo_n >= min_n
  n_above <- sum(eligible & (x > threshold))

  positive <- (p_value < 0.05) & (x_median >= median_rule) & (n_above >= min_above)
  null_result <- (ci_90[1] >= -0.10 & ci_90[2] <= 0.10) | (n_above < 3)

   if (n < 6) {
    v <- "INCONCLUSIVE"
  } else if (positive) {
    v <- "POSITIVE"
  } else if (null_result) {
    v <- "NULL"
  } else {
    v <- "INCONCLUSIVE"
  }
  data.frame(pct, min_n, median_rule,min_above, n_eligible = sum(eligible), n_above, verdict = v)
}

# Step 4: the pre-registered values must reproduce the main script
verdict_for()

# Step 5: change one threshold at a time
sensitivity <- rbind(
  verdict_for(),                      # pre-registered
  verdict_for(pct = 0.90),
  verdict_for(pct = 0.99),
  verdict_for(min_n = 4),
  verdict_for(median_rule = 0.15),
  verdict_for(median_rule = 0.25)
)
sensitivity$flips <- sensitivity$verdict != verdict
sensitivity

# Step 6: save the table for the paper
write.csv(sensitivity, "results/threshold_sensitivity_main.csv", row.names = FALSE)

# Step 7: all 3 x 2 x 3 = 18 combinations, to check that no two changes together flip the verdict
grid <- expand.grid(pct = c(0.90, 0.95, 0.99), min_n = c(4, 5), median_rule = c(0.15, 0.20, 0.25))
grid$verdict <- character(nrow(grid))
for (i in 1:nrow(grid)) {
  grid$verdict[i] <- verdict_for(grid$pct[i], grid$min_n[i], grid$median_rule[i])$verdict
}
grid
table(min_n = grid$min_n, verdict = grid$verdict)

# Step 8: tipping points (how far a threshold can move before the verdict changes)
min(x)                          # weakest track mean
max(abs(unlist(placebo_list)))  # largest |control value| on any track
x_median     

# Step 9: verdict with at least 5 tracks above control
# (decided 10 Dec 2026 after the main-run results; prereg Deviation 1)
verdict_5 <- verdict_for(min_above = 5)
verdict_5
write.csv(verdict_5, "results/verdict_min_above_5.csv", row.names = FALSE)

binom.test(n_above, n, p = 0.05, alternative = "greater")   # P(at least n_above of n by chance)                   # the median rule would have to go above this to fail