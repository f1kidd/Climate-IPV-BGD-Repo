********************************************************************************
* Replication code -- Agricultural outcomes panel (Table 10)
*
* Paper:   Climate Shocks, Attitudes Towards Intimate Partner Violence, and
*          the Protective Role of Climate-Resilience Projects
* Authors: Amanda Guimbeau, Nidhiya Menon, Xinde James Ji
* Journal: Journal of Economic Behavior & Organization (accepted, 2026)
*
* This script contains the estimation code for Table 10 (the mitigating
* effects of BCCT projects on agricultural outcomes). The unit of observation
* is a BDHS cluster x calendar year panel built from remotely sensed land
* cover, NDVI, nighttime lights, and degree days around each cluster,
* combined with weather shocks and BCCT project exposure.
*
* IMPORTANT -- NO DATA ARE DISTRIBUTED WITH THIS PACKAGE.
* The input panels are built around BDHS cluster GPS coordinates, which
* cannot be redistributed under the DHS Program's data use terms. This script
* therefore does NOT run as-is: it documents the exact estimation code
* used to produce the published table. See README.md and DATA_AVAILABILITY.md.
*
* Requirements: Stata 16+; user-written commands reghdfe, outreg2.
********************************************************************************

clear all

* Set to the folder containing the input datasets listed in README.md.
local root ""
cd "`root'"


********************************************************************************
* (0) Assemble the cluster x year panel
********************************************************************************

* Land cover shares within cluster buffers (Copernicus Land Monitoring
* Service, 300m resolution), by panel year
use "data/landcover_1999_buffers_final.dta",clear
append using "data/landcover_2004_buffers_final.dta" "data/landcover_2007_buffers_final.dta" "data/landcover_2011_buffers_final.dta" "data/landcover_2014_buffers_final.dta" "data/landcover_2017_buffers_final.dta"

merge m:1 year clusterno using "data/total_pixels.dta"
drop _merge

* Convert pixel counts in the 10-km buffer to shares of the buffer's maximum
* recorded pixel count. The theoretical number of 300m pixels in a 10-km
* buffer is fixed; the actual maximum varies slightly across buffer/pixel
* pairs. Scaling by the maximum avoids overstating shares where part of the
* buffer is not land mass (ocean pixels are recorded as missing).
ds *b10
local varlist = r(varlist)
foreach v of local varlist {
	replace `v' = `v' / max_pixel_b10
}

* Panel identifiers: dhs_clust/dhs_year index the BDHS cluster; yrb is the
* panel (calendar) year
gen dhs_clust = clusterno
gen dhs_year = year

* Nighttime lights (harmonized DMSP/VIIRS)
merge 1:1 clusterno year yrb using "data/DHS_NTL_all_final.dta"
keep if _merge==3
drop _merge

* Growing and extreme degree days (aman and boro seasons)
merge 1:1 dhs_clust dhs_year yrb using "data/degree_days_wide_full.dta"
keep if _merge==3
drop _merge

* NDVI (MODIS MOD13A3). aman_diff_710 is the within-season NDVI growth for
* the aman (monsoon, rainfed) season: NDVI in month 10 minus NDVI in month 7
merge 1:1 clusterno year yrb using "data/DHS_NDVI_all.dta"
keep if _merge==3
drop _merge

* Weather shocks (measured over the 36 months prior to each panel year)
merge 1:1 clusterno year yrb using "data/num_shocks_annual.dta"
keep if _merge==3
drop _merge

* BCCT project exposure
merge 1:1 clusterno year yrb using "data/BCCT_panel.dta"
keep if _merge==3
drop _merge

* Agriculture-dependent communities (2011 Census upazila employment shares;
* matches the estimation sample of the main analysis)
merge m:1 dhs_clust dhs_year using "data/cluster_employ_agric.dta"
keep if _merge==3
drop _merge

* Active BCCT project indicator
gen active_proj = 0
replace active_proj = 1 if num_active_BCCT > 0

* Fixed effects; standard errors clustered at the BDHS cluster level
egen distid_svyear =group(district_id yrb)
egen clusterno_year = group(dhs_clust dhs_year)


********************************************************************************
* Table 10: The mitigating effects of BCCT projects
* Outcomes: share of rainfed cropland, share of irrigated cropland (10-km
* buffer), and aman-season NDVI growth. For each outcome: climate shocks
* alone, then interacted with active BCCT project presence.
* Sample: agriculture-dependent communities
* Output: tables/agriculture_simplified.xls
********************************************************************************

local shock_36 "num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a"
local degree_days "GDD_32_10pts_aman_season GDD_32_10pts_boro_season EDD_32_10pts_aman_season EDD_32_10pts_boro_season"

local outcome_list "agric_rainfedcrop_tot_b10 agric_irrigatedcrop_b10 aman_diff_710"

erase tables/agriculture_simplified.xls
erase tables/agriculture_simplified.txt

foreach Y of local outcome_list{
    reghdfe `Y' `shock_36' `degree_days' if(d_employ_agric==1),absorb(district_id yrb distid_svyear) cluster(clusterno_year)
    outreg2 using tables/agriculture_simplified.xls, `append' dec(4) ctitle(`Y' BCCT_dum_36)
    reghdfe `Y' `shock_36' c.num_36mths_rain1b##c.active_proj  `degree_days' if(d_employ_agric==1),absorb(district_id yrb distid_svyear) cluster(clusterno_year)
    outreg2 using tables/agriculture_simplified.xls, `append' dec(4) ctitle(`Y' BCCT_dum_36)
}

********************************************************************************
* End of file
********************************************************************************
