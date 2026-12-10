#We are trying to answear : Is the constrast bigger than 0 on average? 
#( does band A -GPS L2)- have extra power near Kaliningrad?
# NAVTRACE block 7: statistics
# Question: does band A (GPS L2) have extra power near Kaliningrad?
# H0: theta = 0 (track mean contrasts are centred on 0: no jammer)
# H1: theta > 0 (track mean contrasts are centred above 0: jammer adds power)
# Unit of analysis: the track (passes on the same track are near-copies)

library(lme4)

# Step 1: load the data
getwd()
passes<-read.csv("results/main_pass_contrasts.csv")
head(passes)
str(passes)
# Step 2: drop passes with no contrast (008D: no near-zone blocks)
passes[is.na(passes$contrast),] #passes$contrast: the $ takes one column out of the data frame
#passes[ rows , columns ]: square brackets select from a data frame. Nothing after the comma means "all columns". Don't forget the comma.
#we dont need the passed with no contrast 
passes_ok<- passes[!is.na(passes$contrast),]
nrow(passes_ok) #number of rows left after removing the ones with NA contarst 

# one number per track (passes on the same track are not independent, so we need to average them)
track_means<- aggregate(contrast~track, data = passes_ok, FUN = mean)
#take contrast, gropu it by track and apply mean to each group 
track_means

# describe the 7 track means
x<- track_means$contrast #vector of constrasts
n<- length(x)
x_bar<- mean(x)
s<- sd(x) 
n
x_bar
s

dotchart(x, labels = track_means$track, xlab = "contrast (dex)")
abline(v = 0, lty = 2, col = rgb(1, 0, 1)) # a vertical dashedline at 0 as H_0 

# Step 5: exact one-sided sign-flip test on the track means
number_of_flips <-2^n
signs <- as.matrix(expand.grid(rep(list(c(-1,1)),n))) 
flipped_means <- numeric(number_of_flips) 
for(i in 1:number_of_flips)
{
  flipped_means[i] <- mean(signs[i,] *x)
}
p_value <- mean(flipped_means >= x_bar)
number_of_flips
p_value 

# Step 6: bootstrap 90% interval for theta (resample the track means)
set.seed(1)
B <- 10000
boot_means <- replicate(B, mean(sample(x, replace = TRUE)))
ci_90 <- quantile(boot_means, c(0.05, 0.95))
ci_90          # in dex
10 * ci_90     # in dB

hist(boot_means, breaks = 40, xlab = "bootstrap mean (dex)")
abline(v = ci_90, col = "blue", lty = 2)

# Step 7: per-track control threshold = 95th percentile of |placebo values|
tracks <- track_means$track
placebo_n <- numeric(n)
threshold <- numeric(n)
for (j in 1:n) {
  text_values <- passes_ok$placebo_values[passes_ok$track == tracks[j]]
  values <- as.numeric(unlist(strsplit(text_values, " ")))
  values <- values[!is.na(values)]
  placebo_n[j] <- length(values)
  threshold[j] <- quantile(abs(values), 0.95)
}
eligible <- placebo_n >= 5          # the plan: threshold only with >= 5 values
above <- eligible & (x > threshold)

control_table <- data.frame(track = tracks, mean = round(x, 3), placebo_n, threshold = round(threshold, 3), eligible, above)
control_table
n_above <- sum(above)
n_above

x_median <- median(x)
# Step 8: verdict
positive <- (p_value < 0.05) & (x_median >= 0.20) & (n_above >= 6)
null_result <- (ci_90[1] >= -0.10 & ci_90[2] <= 0.10) | (n_above < 3)

enough_tracks <- n >= 6   # prereg 6: fewer than 6 tracks with usable data -> INCONCLUSIVE

if (!enough_tracks) {
  verdict <- "INCONCLUSIVE"
} else if (positive) {
  verdict <- "POSITIVE"
} else if (null_result) {
  verdict <- "NULL"
} else {
  verdict <- "INCONCLUSIVE"
}
verdict
verdict

#step 9: the mixed model

passes_ok$direction <- substr(passes_ok$track, 4, 4)

model <- lmer(contrast ~ 1 + direction + (1 | track), data = passes_ok)
summary(model)
confint(model)

#step 10: land vs sea passes

land_sea <-aggregate(cbind(contrast_land, contrast_sea) ~ track, data = passes_ok, FUN = mean) 
land_sea$diff <- land_sea$contrast_land - land_sea$contrast_sea
land_sea

plot(land_sea$contrast_land, land_sea$contrast_sea, xlab = "land contrast (dex)", ylab = "sea contrast (dex)")
abline(a = 0, b = 1, lty = 2)
text(land_sea$contrast_land, land_sea$contrast_sea, land_sea$track, pos = 3)

# Step 11: one-sample t-test on the track means (comparison with the sign-flip; prereg Deviation 1)
qqnorm(x)
qqline(x)
shapiro.test(x)
t_result <- t.test(x, mu = 0, alternative = "greater")
t_result
t_ci_90 <- t.test(x, mu = 0, conf.level = 0.90)$conf.int
t_ci_90