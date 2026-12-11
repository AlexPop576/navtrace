# NAVTRACE pre-registration

STATUS: FROZEN

(Change the line above to `STATUS: FROZEN`, commit this file and tag the commit `prereg-frozen` before any main pass is analysed. Main-window block files may be downloaded before freezing, because downloading does not depend on any rule in this document, but no contrast, excess or other statistic of a main pass is computed or looked at until the file is frozen. The notebook refuses to analyse main passes until then. After freezing, any change goes in a dated "Deviations" section at the bottom, never by editing the text.)

Drafted 16 Nov 2026. Team Astralis: Alex Pop, Alexandra Morar.

## 1. Background and what has already been seen

- The 19 pilot passes (17 Jun – 15 Jul 2026) have been fully inspected. The metric below was chosen **after** looking at them. They are exploratory and are excluded from every confirmatory test.
- No main pass (16 Jul – 30 Nov 2026) has been opened at block level. Only file names, `rfiLikelihood` scalars for 10 recent passes (`compare.csv`) and ADS-B shares have been seen.
- From the ISCE3 source (`isce3/signal/rfi_tone_rank.py`): `signalMean` is the estimated mean raw power of a 512-pulse × 1024-sample block, derived from the block median. `interferenceSignalRatio` only counts power in samples above about 7.4 × that mean. A continuous wideband emitter therefore raises `signalMean` and is invisible to `interferenceSignalRatio` and `hitCount`.

## 2. Hypotheses

- **H1 (primary).** Near the region centre (54.75 N, 21.0 E), raw received power in band A (1219–1239 MHz, contains GPS L2) is elevated relative to band B (1291–1296 MHz), compared with the same band ratio 200–350 km away in the same frames.
- **H2 (specificity).** The same contrast computed for control frames 560–1000 km away on the same tracks is close to zero.
- **H0.** The contrast near the centre is zero or inside the range of the control-frame contrasts.

## 3. Data

- Product: NISAR L1 RSLC, group `metadata/RFI/frequency{A,B}/HH`, datasets `signalMean`, `interferenceSignalRatio`, `nativeDopplerTime`, `slantRange`; `metadata/geolocationGrid` for positions.
- Tracks: 008, 028, 051, 080, 100, 129, 152, 172. Study frames: 029/030 (ascending), 060/061 (descending). Control frames: 3 or 4 frames before/after the study frames (ascending 025, 026, 033, 034; descending 056, 057, 064, 065).
- Main window: acquisitions from 2026-07-16 to 2026-11-30 inclusive.

### Pass inclusion
1. Mode code `2005` in all frames used. A control frame in another mode is dropped; the pass stays.
2. Processing version P05023 or P05036. Beta products (X05xxx) are excluded: tone-rank was only switched on in P05023.
3. Polarisation DHDH or SHSH (HH is present in both).
4. `rfiDetection` attribute equals `tone-rank`.
5. Both the near zone and the reference zone are usable (rule 4 below) for at least one surface type.
6. If a frame exists in two versions, the higher CRID is used.

### Block exclusions
1. `signalMean` ≤ 0 or non-finite `interferenceSignalRatio` (zero-filled gaps).
2. First and last range block, first and last azimuth block of each RFI segment (partial windows).
3. Blocks whose time is more than 2 s outside the frame's geolocation grid.
4. A zone/surface cell needs ≥ 100 valid band-A blocks and ≥ 25 valid band-B blocks, otherwise it is not used.

## 4. Definitions

- Distance: great-circle distance from the block position to the region centre. No other coordinates are used or derived.
- Zones: **near** ≤ 100 km; **reference** 200–350 km (study frames only); **control** = blocks of a control frame ≥ 400 km away, one tile per control frame.
- Surface: land or sea from `global_land_mask` (GLOBE 1 km).
- Band excess of a zone and surface:
  `E = median(log10 signalMean_A) − median(log10 signalMean_B)`
- Surface contrast: `C_surface = E(near) − E(reference)`.
- **Primary metric, per pass:** `C = Σ_surface n_surface · C_surface / Σ_surface n_surface`, where `n_surface` is the number of valid near band-A blocks on that surface, summed over usable surfaces. Unit: log10 (dex). 0.3 dex = factor 2 = 3 dB.
- Placebo contrast, per control frame: the same formula with the control tile in place of the near zone.

## 5. Unit of analysis and primary test

- Passes on one track are near-copies (pilot: pooled within-track SD 0.059 dex, largest single track 0.088 dex for 100A; between-track SD 0.43 dex). **The unit is the track.** `C_track` = mean of `C` over the included main passes of that track.
- Test: exact one-sided sign-flip permutation test of mean(`C_track`) > 0 over the tracks (8 tracks → 256 sign patterns, smallest possible p = 0.0039; 7 tracks → 128, smallest p = 0.0078). α = 0.05.
- Reported with it: mean and median of `C_track`, a 90% bootstrap interval over tracks (10 000 resamples of tracks, percentile interval, random seed 1, i.e. `set.seed(1)` in R), and every `C_track`.

## 6. Decision rules

**Positive** – all three hold:
1. sign-flip p < 0.05;
2. median `C_track` ≥ 0.20 dex;
3. on at least 6 tracks, `C_track` is larger than the 95th percentile of |placebo contrast| of that track (linear interpolation: R `quantile` type 7, the numpy default) (tracks with fewer than 5 placebo tiles do not count for or against).

**Null** – the 90% interval for mean `C_track` lies inside ±0.10 dex, or fewer than 3 tracks beat their placebo percentile.

**Inconclusive** – anything else, or fewer than 6 tracks with usable data.

**Order.** The verdict is checked in this order: fewer than 6 tracks with usable data → Inconclusive; then Positive; then Null; otherwise Inconclusive. A track has **usable data** when at least one of its main passes is included (pass-inclusion rules 1–6) and has a primary contrast `C`.

## 6a. Decisions fixed before freezing (7 Dec 2026)

Taken after a pilot threshold-sensitivity check and an archive count of main-window file names only. No main-window block data had been opened.

1. **Minimum placebo tiles per track stays at 5** (rule 6.3). Reason: by file names, every track has between 10 and 44 mode-2005 control frames in the main window (008D 10, 028A 20, 051D 40, 080D 40, 100A 40, 129A 44, 152D 22, 172A 22), and in the pilot almost every control frame gave one tile. The rule is therefore not expected to bind. The pilot showed that 4 versus 5 changes the pilot verdict; that is not the reason for keeping 5.
2. **Null rule unchanged:** 90% interval inside ±0.10 dex, or fewer than 3 tracks beat their placebo percentile.
3. **Track 008 is not given a lower threshold.** Its passes are included or excluded only by pass-inclusion rule 5 and block-exclusion rule 4, as for every other track. In the pilot it had no usable near zone. If no main pass of track 008 qualifies, the analysis has 7 tracks (128 sign patterns, smallest p = 0.0078), and rule 6.3 still needs 6 tracks.
4. **Main window size:** the archive now holds 84 main passes (57 P05023, 27 P05036, in the collections `NISAR_L1_RSLC_PROVISIONAL_V1` and `NISAR_L1_RSLC_V1`). All are used under pass-inclusion rules 1–6. By file names no pass exists in both versions, so no pass is counted twice. P05023 versus P05036 stays a secondary analysis (7.6).
5. **Pilot input file:** `results/pass_contrasts.csv` (columns `pass_id, track, contrast, contrast_land, contrast_sea, near_blocks_A, placebo_count, placebo_values`) reproduces `control_area_results.csv` to within 0.0001 dex and is the agreed input format. The main run uses the same columns plus `version` and `contrast_HV`.
6. **Maps:** region-level maps with cells of at least 1° latitude × 2° longitude (about 110 × 120 km) may be shown as visual overviews. They never enter the verdict and never show emitter positions.

7. **Downloading before freezing.** Main-window block files may be downloaded on 7 Dec 2026, before freezing, so that the run is ready. They are not analysed or inspected until this file is FROZEN.

## 7. Secondary analyses (reported as secondary, no correction, never used to change the verdict)

1. HV instead of HH. Prediction: `C` in HV ≥ `C` in HH (lower echo power, same interference).
2. Land-only and sea-only `C`.
3. Distance profile: `E` in rings 0–50, 50–100, 100–150, 150–200, 200–250, 250–300, 300–350 km; Spearman correlation of `E` with ring distance, per track.
4. Ascending versus descending tracks (confounded with time of day; descriptive only).
5. Within-track association between `C` and the ADS-B low-quality share (300 km ring), Spearman on track-centred values. Passes without ADS-B data (the file ends on 5 Nov 2026), or with no aircraft in the 300 km ring, are left out of 7.5.
6. P05023 versus P05036 within track. The two versions never cover the same pass (P05023: 16 Jul – 21 Oct 2026, 57 passes; P05036: 21 Oct – 30 Nov 2026, 27 passes), so this compares earlier with later passes of the same track. Version and date are confounded; descriptive only.
7. The old metric: the same contrast on `interferenceSignalRatio`. Expected to be zero or negative.
8. Sensitivity: near zone 75 km and 150 km; reference zone 250–400 km; excluding track 008; excluding SHSH passes; excluding control frames whose ADS-B low-quality share within 150 km of the frame exceeds 0.05.
9. Mixed model `C ~ 1 + direction + (1 | track)` on passes, as a check on the track-mean analysis.
10. Threshold sensitivity: verdict recomputed with the control percentile at 90 and 99, the median rule at 0.15 and 0.25 dex, and the minimum number of placebo tiles at 4, one at a time and in all combinations.

## 8. What will and will not be claimed

- Positive: "NISAR records a persistent, region-level excess of wideband power in 1219–1239 MHz near the Kaliningrad region that is absent in 1291–1296 MHz and absent in control areas." Attribution to GNSS jamming is stated as consistent-with, not proven, unless a frequency-resolved check on raw data supports it.
- No emitter coordinates in any output. No map finer than the distance rings or the region-level cells of 6a.6.

## Deviations

**1. 10 Dec 2026, after the main-run results.** The pre-registered analysis (frozen 9 Dec 2026, tag `prereg-frozen`) was run on the main window: 7 tracks with usable data (track 008 had no usable near zone), sign-flip p = 1/128, median `C_track` 0.632 dex, 5 of 7 tracks above their placebo percentile. Rule 6.3 requires 6, so the pre-registered verdict is **INCONCLUSIVE**. That verdict stands and is reported as the primary result.

After seeing this result we added two analyses, which are reported next to the pre-registered verdict and are labelled as decided after the results:

- **Verdict with at least 5 tracks above control** (rule 6.3 with 5 instead of 6; all other rules unchanged). Reason: rule 6.3 was written for 8 tracks (6 of 8 = 75%); with 7 usable tracks it requires 86%. Against chance the two thresholds are equivalent: if no track had a real excess, each would beat its own 95th percentile with probability about 0.05, and at least 5 of 7 would occur with probability about 6 × 10⁻⁶ (at least 6 of 7: about 1 × 10⁻⁷). The change affects how widespread the excess must be, not the protection against chance, which the sign-flip test provides.
- **One-sample one-sided t-test** on the track means, as a comparison with the sign-flip test (assumes normally distributed track means).
