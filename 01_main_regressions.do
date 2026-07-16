********************************************************************************
* Replication code -- Main regressions (BDHS samples)
*
* Paper:   Climate Shocks, Attitudes Towards Intimate Partner Violence, and
*          the Protective Role of Climate-Resilience Projects
* Authors: Amanda Guimbeau, Nidhiya Menon, Xinde James Ji
* Journal: Journal of Economic Behavior & Organization (accepted, 2026)
*
* This script contains the estimation code for the regression exhibits based
* on the Bangladesh DHS samples:
*   Tables 2-9 and 11; Appendix Tables A1-A7, A9-A11, A13, A15.
* Table 10 is produced by 02_agriculture_bcct_panel.do.
* Table 1, Appendix Table A8, and Appendix Table A14 are descriptive exhibits
* and involve no regression code. Appendix Table A12 (propensity score
* matching) is not part of this package.
*
* IMPORTANT -- NO DATA ARE DISTRIBUTED WITH THIS PACKAGE.
* The Bangladesh DHS microdata (including GPS coordinates and the 2007
* domestic violence module) cannot be redistributed under the DHS Program's
* data use terms. This script therefore does NOT run as-is: it documents the
* exact estimation code used to produce the published tables. See README.md
* and DATA_AVAILABILITY.md.
*
* Requirements: Stata 16+; user-written commands reghdfe, outreg2, todummy.
********************************************************************************

clear all
set more off

* Set to the folder containing the input datasets listed in README.md.
local root ""
cd "`root'"


********************************************************************************
* (0) Sample construction: controls, fixed effects, outcomes, sub-samples
* Input: data/basic_women_2011_17_final.dta
*        (BDHS 2011/2014/2017 women's samples merged with cluster-level
*         weather variables)
********************************************************************************

use "data/basic_women_2011_17_final.dta", clear

drop wid_1
egen wid_1 = group(pid hhno dhs_clust mth_int dhs_year)
sort wid_1

* Individual controls
* Husband's age = 96+ codes in the 2011 wave are set to missing
replace husb_age=. if husb_age>95

gen muslim=0
replace muslim=1 if religion==1
replace muslim=. if religion==.

global ind_controls "age husb_age rural w_educ_primary w_educ_secondary w_educ_tertiary educ_m_primary educ_m_secondary educ_m_tertiary muslim age_firstcoh num5_child"

* Contemporaneous weather controls (temperature bins, rainfall and its square)
gen actual_rain2 = actual_rain^2
global actual_weather "bin_temp_0to5 bin_temp_5to10 bin_temp_10to15 bin_temp_15to20 bin_temp_25to30 bin_temp_30plus actual_rain actual_rain2"

* Fixed effects; standard errors clustered at the BDHS cluster-year level
rename NAME_1 region_1
rename NAME_2 district
egen district_id = group(district)
egen distid_svyear = group(district_id dhs_year)
egen distid_svymth = group(district_id mth_int)
egen clusterno_year = group(dhs_clust dhs_year)

* Dependent variable: agrees with at least one reason for wife beating
gen att_dv_1=0
replace att_dv_1=1 if jus_beating_1==1|jus_beating_2==1|jus_beating_3==1|jus_beating_4==1|jus_beating_5==1
replace att_dv_1=. if jus_beating_1==.|jus_beating_2==.|jus_beating_3==.|jus_beating_4==.|jus_beating_5==.
la var att_dv_1 "agrees with at least one reason for beating"

* Wealth-quintile sub-samples
gen poorest_poor=0
replace poorest_poor=1 if poorest==1|poor==1
replace poorest_poor=. if poorest==.|poor==.
la var poorest_poor "lowest and second wealth quintiles"

gen poorest_poor_mid=0
replace poorest_poor_mid=1 if poorest==1|poor==1|middle==1
la var poorest_poor_mid "lowest, second, third wealth quintiles"
gen all_sample = 1

* Agriculture-dependent communities: upazila share of employment in
* agriculture (2011 Census), above/below median
drop d_employ_agric
drop d0_employ_agric
todummy employ_agric,median
replace d_employ_agric=. if employ_agric==.
la var d_employ_agric "agricultural employment: above or below average"
gen d0_employ_agric = -(d_employ_agric - 1)
replace d0_employ_agric=. if employ_agric==.

* Employment in agriculture at the individual/household level
gen agric_m=0
replace agric_m=. if husb_occ==0|husb_occ==98|husb_occ==99|husb_occ==99998|husb_occ==.
replace agric_m=1 if husb_occ==11|husb_occ==12|husb_occ==13|husb_occ==14|husb_occ==15

gen agric_f=0
replace agric_f=. if woman_occ==0|woman_occ==98|woman_occ==99|woman_occ==.
replace agric_f=1 if woman_occ==11|woman_occ==12|woman_occ==13|woman_occ==14|woman_occ==15

gen agric_hh=0
replace agric_hh=1 if agric_f==1|agric_m==1
replace agric_hh=. if agric_f==.|agric_m==.

* Women's agency indicators
* Participation in decisions (childcare item not available in 2017)
gen nodecide = 0
replace nodecide=1 if decide_healthcare==0&decide_purchases==0&decide_visits==0&decide_chhealth==0
replace nodecide=. if decide_healthcare==.|decide_purchases==.|decide_visits==.|decide_chhealth==.

gen decision_index = (decide_healthcare + decide_purchases + decide_visits)/3
replace decision_index=. if decide_healthcare==.|decide_purchases==.|decide_visits==.


********************************************************************************
* Table 2: The effects of climate shocks on women's attitudes towards IPV
* Output: raw_table/draft01_T2.xls
********************************************************************************

erase raw_table/draft01_T2.xls
erase raw_table/draft01_T2.txt

local varlist "all_sample d_employ_agric d0_employ_agric poorest_poor_mid poorest_poor poorest"
foreach X of local varlist {
reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a  $ind_controls $actual_weather [aw= iweight] if(`X'==1),absorb(distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/draft01_T2.xls,`replace' dec(3) ctitle(`X')
}


********************************************************************************
* Appendix Table A5: Robustness checks (Panels A-D)
* Output: raw_table/draft01_TA1a.xls
********************************************************************************

erase raw_table/draft01_TA1a.xls
erase raw_table/draft01_TA1a.txt

* Panel A: logarithmic form of the shock measures
gen lograinb_36=log(1+num_36mths_rain1b)
gen lograina_36=log(1+num_36mths_rain1a)
gen logtemp_36=log(1+num_36mths_temp1a)

local varlist "all_sample d_employ_agric d0_employ_agric poorest_poor_mid poorest_poor poorest"
foreach X of local varlist {
reghdfe att_dv_1 lograinb_36 lograina_36 logtemp_36  $ind_controls $actual_weather [aw= iweight] if(`X'==1),absorb(distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/draft01_TA1a.xls,`append' dec(3) ctitle(`X')
}

* Panel B: control for years lived in the same residence (selective migration);
* variable available only in the 2017 wave
gen yrs_lived1 = yrlived_residence
replace yrs_lived1 = age if yrlived_residence==95
replace yrs_lived1=. if yrlived_residence==.

local varlist "all_sample d_employ_agric d0_employ_agric poorest_poor_mid poorest_poor poorest"
foreach X of local varlist {
reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a yrs_lived1 $ind_controls $actual_weather [aw= iweight] if(`X'==1),absorb(distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/draft01_TA1a.xls,`append' dec(3) ctitle(`X')
}

* Panel C: non-linear specification (quartiles of the dry-months measure,
* computed within each sub-sample)
local varlist "all_sample d_employ_agric d0_employ_agric poorest_poor_mid poorest_poor poorest"
foreach X of local varlist {
todummy num_36mths_rain1b if `X'==1,q
reghdfe att_dv_1 num_36mths_rain1b2 num_36mths_rain1b3 num_36mths_rain1b4 num_36mths_rain1a num_36mths_temp1a $ind_controls $actual_weather [aw= iweight] if(`X'==1),absorb(distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/draft01_TA1a.xls,`append' dec(3) ctitle(`X')
drop num_36mths_rain1b1 num_36mths_rain1b2 num_36mths_rain1b3 num_36mths_rain1b4
}

* Panel D: SPEI as an alternative measure of drought (36-month window),
* split into dry (SPEI<=0) and wet (SPEI>0) components
merge m:1 dhs_year dhs_clust mth_int using "data/dhs_Weather_SPEI_short.dta"
drop if _merge==2
drop _merge

drop SPEI36_low
gen SPEI36_low = SPEI36
replace SPEI36_low = 0 if SPEI36 >0
drop SPEI36_high
gen SPEI36_high = SPEI36
replace SPEI36_high = 0 if SPEI36 <0

local varlist "all_sample d_employ_agric d0_employ_agric poorest_poor_mid poorest_poor poorest"
foreach X of local varlist {
	reghdfe att_dv_1 SPEI36_low SPEI36_high $ind_controls $actual_weather [aw= iweight] if(`X'==1),absorb(distid_svymth distid_svyear) cluster(clusterno_year)
	outreg2 using raw_table/draft01_TA1a.xls,`append' dec(3) ctitle(`X')
}


********************************************************************************
* Appendix Table A6: Additional weather controls
* (solar radiation, wind speed, vapor pressure over the same 36-month window)
* Output: raw_table/draft01_add_controls1.xls
********************************************************************************

erase raw_table/draft01_add_controls1.xls
erase raw_table/draft01_add_controls1.txt

global add_controls "solar_rad_36mthsb wind_speed_36mthsb vap_press_36mthsb"

local varlist "all_sample d_employ_agric d0_employ_agric poorest_poor_mid poorest_poor poorest"
foreach X of local varlist {
reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a  $ind_controls $actual_weather $add_controls [aw= iweight] if(`X'==1),absorb(distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/draft01_add_controls1.xls,`append' dec(3) ctitle(`X')
}


********************************************************************************
* Table 6: Dynamic effects (distributed lag model)
* Shocks split into months 1-12, 13-24, and 25-36 before the survey
* Output: raw_table/draft01_lags.xls
********************************************************************************

local varlist "all_sample d_employ_agric d0_employ_agric poorest_poor_mid poorest_poor poorest"
local lags_1b num_12mths_rain1b num_13to24mths_rain1b num_25to36mths_rain1b
local lags_1a num_12mths_rain1a num_13to24mths_rain1a num_25to36mths_rain1a
local lags_temp1a num_12mths_temp1a num_13to24mths_temp1a num_25to36mths_temp1a

erase raw_table/draft01_lags.xls
erase raw_table/draft01_lags.txt

foreach X of local varlist {
	reghdfe att_dv_1 `lags_1b' `lags_1a' `lags_temp1a' $ind_controls $actual_weather [aw= iweight] if(`X'==1),absorb(distid_svymth distid_svyear) cluster(clusterno_year)
	outreg2 using raw_table/draft01_lags.xls,`append' dec(3) ctitle(`X')
}


********************************************************************************
* Table 4: Heterogeneous effects (lowest wealth quintile)
* Columns: rural/urban residence; literacy; cluster prosperity (nightlights)
* Output: raw_table/draft01_het.xls
********************************************************************************

* Residence: individual controls exclude the rural dummy
global ind_controls_1 "age husb_age w_educ_primary w_educ_secondary w_educ_tertiary educ_m_primary educ_m_secondary educ_m_tertiary muslim age_firstcoh num5_child"

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a  $ind_controls_1 $actual_weather [aw= iweight] if(poorest==1&rural==1),absorb(distid_svymth distid_svyear)
outreg2 using raw_table/draft01_het.xls, `append' dec(3) ctitle(rural)

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a  $ind_controls_1 $actual_weather [aw= iweight] if(poorest==1&rural==0),absorb(distid_svymth distid_svyear)
outreg2 using raw_table/draft01_het.xls, `append' dec(3) ctitle(urban)

* Literacy: individual controls exclude the woman's education indicators
global ind_controls_2 "age husb_age rural educ_m_primary educ_m_secondary educ_m_tertiary muslim age_firstcoh num5_child"

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a  $ind_controls_2 $actual_weather [aw= iweight] if(poorest==1&w_illiteracy==0),absorb(distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/draft01_het.xls, `append' dec(3) ctitle(literate)

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a  $ind_controls_2 $actual_weather [aw= iweight] if(poorest==1&w_illiteracy==1),absorb(distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/draft01_het.xls, `append' dec(3) ctitle(illiterate)

* Cluster prosperity: above/below median nighttime light density
gen lognight_svyr = log(1+nighttime_5pts)
todummy lognight_svyr if poorest==1,median

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a  $ind_controls $actual_weather [aw= iweight] if(poorest==1&d_lognight_svyr==1),absorb(distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/draft01_het.xls, `append' dec(3) ctitle(`s' prosper)

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a  $ind_controls $actual_weather [aw= iweight] if(poorest==1&d_lognight_svyr==0),absorb(distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/draft01_het.xls, `append' dec(3) ctitle(`s' not prosper)


********************************************************************************
* Table 5: The effects of climate shocks on women's agency indicators
* Panel A: agricultural households, lowest wealth quintile
* Panel B: women employed in agriculture, lowest wealth quintile
* Restricted fixed effects due to small sample sizes
* Outputs: raw_table/draft01_otherindhh1.xls, raw_table/draft01_otherindF.xls
********************************************************************************

* Panel A
reghdfe nodecide num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_hh==1),absorb(district_id mth_int dhs_year) cluster(clusterno_year)
outreg2 using raw_table/draft01_otherindhh1.xls,`append' dec(3)

reghdfe decision_index num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_hh==1),absorb(district_id mth_int dhs_year) cluster(clusterno_year)
outreg2 using raw_table/draft01_otherindhh1.xls,`append' dec(3)

* Freedom of movement (not available in 2017)
reghdfe alone_healthys num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_hh==1),absorb(district_id mth_int dhs_year) cluster(clusterno_year)
outreg2 using raw_table/draft01_otherindhh1.xls,`append' dec(3)

reghdfe wm_control_earnings num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_hh==1),absorb(district_id mth_int dhs_year) cluster(clusterno_year)
outreg2 using raw_table/draft01_otherindhh1.xls,`append' dec(3)

* Panel B
reghdfe nodecide num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_f==1),absorb(district_id mth_int dhs_year) cluster(clusterno_year)
outreg2 using raw_table/draft01_otherindF.xls,`append' dec(3)

reghdfe decision_index num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_f==1),absorb(district_id mth_int dhs_year) cluster(clusterno_year)
outreg2 using raw_table/draft01_otherindF.xls,`append' dec(3)

reghdfe alone_healthys num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_f==1),absorb(district_id mth_int dhs_year) cluster(clusterno_year)
outreg2 using raw_table/draft01_otherindF.xls,`append' dec(3)

reghdfe wm_control_earnings num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_f==1),absorb(district_id mth_int dhs_year) cluster(clusterno_year)
outreg2 using raw_table/draft01_otherindF.xls,`append' dec(3)


********************************************************************************
* Table 7: The heterogeneous effects of climate shocks in agriculture
* Panels A/B: above vs. below median upazila agricultural employment
*             (medians computed within each wealth sub-sample)
* Panel C:    interaction with the agri-food climate vulnerability index
*             (upper quartile), from the Nationwide Climate Vulnerability
*             Assessment in Bangladesh
* Outputs: raw_table/draft01_agric_upaz11.xls, raw_table/draft01_agric_vul_index.xls
********************************************************************************

* Panels A and B
drop d_employ_agric
todummy employ_agric,median
reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a $ind_controls $actual_weather [aw= iweight] if(d_employ_agric==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/draft01_agric_upaz11.xls, `append' dec(3)

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a $ind_controls $actual_weather [aw= iweight] if(d_employ_agric==0),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/draft01_agric_upaz11.xls, `append' dec(3)
drop d_employ_agric

todummy employ_agric if poorest_poor_mid==1,median
reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a $ind_controls $actual_weather [aw= iweight] if(poorest_poor_mid==1 &d_employ_agric==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/draft01_agric_upaz11.xls, `append' dec(3)

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a $ind_controls $actual_weather [aw= iweight] if(poorest_poor_mid==1 &d_employ_agric==0),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/draft01_agric_upaz11.xls, `append' dec(3)
drop d_employ_agric

todummy employ_agric if poorest_poor==1,median
reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a $ind_controls $actual_weather [aw= iweight] if(poorest_poor==1 &d_employ_agric==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/draft01_agric_upaz11.xls, `append' dec(3)

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a $ind_controls $actual_weather [aw= iweight] if(poorest_poor==1 &d_employ_agric==0),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/draft01_agric_upaz11.xls, `append' dec(3)
drop d_employ_agric

todummy employ_agric if poorest==1,median
reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a $ind_controls $actual_weather [aw= iweight] if(poorest==1 &d_employ_agric==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/draft01_agric_upaz11.xls, `append' dec(3)

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a $ind_controls $actual_weather [aw= iweight] if(poorest==1 &d_employ_agric==0),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/draft01_agric_upaz11.xls, `append' dec(3)
drop d_employ_agric

todummy employ_agric,median

* Panel C: agri-food vulnerability index (quartiles computed within sample)
* (a) Full sample
gen vul_index_agric= (vul_cropyd + vul_livestd + vul_ld_agr)/3
todummy vul_index_agric,q
gen sh_vul_index_agric4= num_36mths_rain1b*vul_index_agric4

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a vul_index_agric4 sh_vul_index_agric4  $ind_controls $actual_weather [aw= iweight],absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
test num_36mths_rain1b = -sh_vul_index_agric4
outreg2 using raw_table/draft01_agric_vul_index.xls, `append' dec(3)
drop vul_index_agric* sh_vul_index_agric4

* (b) Three lowest quintiles
gen vul_index_agric= (vul_cropyd + vul_livestd + vul_ld_agr)/3
todummy vul_index_agric if poorest_poor_mid==1,q
gen sh_vul_index_agric4= num_36mths_rain1b*vul_index_agric4

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a vul_index_agric4 sh_vul_index_agric4  $ind_controls $actual_weather [aw= iweight] if(poorest_poor_mid==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
test num_36mths_rain1b = -sh_vul_index_agric4
outreg2 using raw_table/draft01_agric_vul_index.xls, `append' dec(3)
drop vul_index_agric* sh_vul_index_agric4

* (c) Two lowest quintiles
gen vul_index_agric= (vul_cropyd + vul_livestd + vul_ld_agr)/3
todummy vul_index_agric if poorest_poor==1,q
gen sh_vul_index_agric4= num_36mths_rain1b*vul_index_agric4

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a vul_index_agric4 sh_vul_index_agric4  $ind_controls $actual_weather [aw= iweight] if(poorest_poor==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
test num_36mths_rain1b = -sh_vul_index_agric4
outreg2 using raw_table/draft01_agric_vul_index.xls, `append' dec(3)
drop vul_index_agric* sh_vul_index_agric4

* (d) Lowest quintile
gen vul_index_agric= (vul_cropyd + vul_livestd + vul_ld_agr)/3
todummy vul_index_agric if poorest==1,q
gen sh_vul_index_agric4=num_36mths_rain1b*vul_index_agric4

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a vul_index_agric4 sh_vul_index_agric4  $ind_controls $actual_weather [aw= iweight] if(poorest==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
test num_36mths_rain1b = -sh_vul_index_agric4
outreg2 using raw_table/draft01_agric_vul_index.xls, `append' dec(3)
drop vul_index_agric* sh_vul_index_agric4


********************************************************************************
* Appendix Table A7: The effects of climate shocks on tolerance of IPV in
* agriculture (husband's sector of employment and woman's work status)
* Panel A: husband employed in agriculture
* Panel B: husband not employed in agriculture
* Panel C: husband in agriculture, woman works
* Panel D: husband in agriculture, woman does not work
* Output: raw_table/draft01_agric1.xls
********************************************************************************

* Panel A
local varlist "all_sample poorest_poor_mid poorest_poor poorest"
foreach X of local varlist {
reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a  $ind_controls $actual_weather [aw= iweight] if(`X'==1 & agric_m==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/draft01_agric1.xls,`append' dec(3) ctitle(`X')
}

* Panel B
local varlist "all_sample poorest_poor_mid poorest_poor poorest"
foreach X of local varlist {
reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a  $ind_controls $actual_weather [aw= iweight] if(`X'==1 &agric_m==0),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/draft01_agric1.xls,`append' dec(3) ctitle(`X')
}

* Panel C
local varlist "all_sample poorest_poor_mid poorest_poor poorest"
foreach X of local varlist {
reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a  $ind_controls $actual_weather [aw= iweight] if(`X'==1 & agric_m==1 & woman_work==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/draft01_agric1.xls,`append' dec(3) ctitle(`X' husband ag, women work)
}

* Panel D
local varlist "all_sample poorest_poor_mid poorest_poor poorest"
foreach X of local varlist {
reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a  $ind_controls $actual_weather [aw= iweight] if(`X'==1 & agric_m==1 & woman_work==0),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/draft01_agric1.xls,`append' dec(3) ctitle(`X' husband ag, women not work)
}


********************************************************************************
* Merge with BCCT project data (digitized from the Bangladesh National Portal
* and matched to upazilas)
* Input: data/active_inactive_future_final.dta
********************************************************************************

merge 1:1 wid_1 using "data/active_inactive_future_final.dta"

la var active_proj "proj. before interview whether completed or not"
la var inactive_proj "proj. to be active after interview"
la var active_proj_still "proj. before int. and still active at int."
la var active_proj_b4 "proj. before interview but not in survey year"
la var active_proj_comp "proj before interview but completed"
la var num_act_proj "number of active_proj"
la var num_inact_proj "number of inactive_proj"

* Interactions of the drought shock with BCCT exposure
gen drysh_act_aid = num_36mths_rain1b*active_proj
gen drysh_inact_aid = num_36mths_rain1b*inactive_proj
gen drysh_num_act_aid = num_36mths_rain1b*num_act_proj
gen drysh_num_inact_aid = num_36mths_rain1b*num_inact_proj


********************************************************************************
* Appendix Table A9: Climate shocks, attitudes towards IPV, and BCCT projects
* (full sample and sub-samples, no restriction to agriculture-dependent areas)
* Output: raw_table/aid_all_nr1.xls
********************************************************************************

erase raw_table/aid_all_nr1.xls
erase raw_table/aid_all_nr1.txt

local varlist "all_sample d_employ_agric d0_employ_agric poorest_poor_mid poorest_poor poorest"
foreach X of local varlist {
reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a active_proj drysh_act_aid $ind_controls $actual_weather [aw= iweight] if(`X'==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
lincom num_36mths_rain1b+drysh_act_aid
local est1 = r(estimate)
test num_36mths_rain1b = - drysh_act_aid
local f1=r(F)
local p1=r(p)
outreg2 using raw_table/aid_all_nr1.xls,`append' dec(3) ctitle(`X') addstat("Joint test: num. of dry months + (num. of dry months x BCCT) = 0", `est1', "F-statistic", `f1', "p-value", `p1')
}


********************************************************************************
* Table 8: Climate shocks, attitudes towards IPV, and BCCT projects
* Sample: agriculture-dependent communities (above median employment in
* agriculture). Columns: BCCT dummy; + inactive projects; number of projects;
* + number of inactive projects
* Output: raw_table/results_aid_agric_fin1.xls
********************************************************************************

erase raw_table/results_aid_agric_fin1.xls
erase raw_table/results_aid_agric_fin1.txt

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a active_proj drysh_act_aid $ind_controls $actual_weather [aw= iweight] if(d_employ_agric==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
lincom num_36mths_rain1b+drysh_act_aid
local est1 = r(estimate)
test num_36mths_rain1b = - drysh_act_aid
local f1=r(F)
local p1=r(p)
outreg2 using raw_table/results_aid_agric_fin1.xls,`append' dec(3) ctitle(`X') addstat("Joint test: num. of dry months + (num. of dry months x BCCT) = 0", `est1', "F-statistic", `f1', "p-value", `p1')

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a active_proj drysh_act_aid inactive_proj drysh_inact_aid $ind_controls $actual_weather [aw= iweight] if(d_employ_agric==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
lincom num_36mths_rain1b+drysh_act_aid
local est1 = r(estimate)
test num_36mths_rain1b = - drysh_act_aid
local f1=r(F)
local p1=r(p)
outreg2 using raw_table/results_aid_agric_fin1.xls,`append' dec(3) ctitle(`X') addstat("Joint test: num. of dry months + (num. of dry months x BCCT) = 0", `est1', "F-statistic", `f1', "p-value", `p1')

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a num_act_proj drysh_num_act_aid $ind_controls $actual_weather [aw= iweight] if(d_employ_agric==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/results_aid_agric_fin1.xls,`append' dec(3)

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a num_act_proj drysh_num_act_aid num_inact_proj drysh_num_inact_aid $ind_controls $actual_weather [aw= iweight] if(d_employ_agric==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
outreg2 using raw_table/results_aid_agric_fin1.xls,`append' dec(3)


********************************************************************************
* Table 9: Climate shocks, attitudes towards IPV, and BCCT projects
* (by wealth, within agriculture-dependent communities; with and without
* inactive projects)
* Output: raw_table/results_aid_subs1aaf.xls
********************************************************************************

erase raw_table/results_aid_subs1aaf.xls
erase raw_table/results_aid_subs1aaf.txt

local varlist "all_sample poorest_poor_mid poorest_poor poorest"
foreach X of local varlist{
	reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a active_proj drysh_act_aid $ind_controls $actual_weather [aw= iweight] if(`X'==1&d_employ_agric==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
	lincom num_36mths_rain1b+drysh_act_aid
	local est1 = r(estimate)
	test num_36mths_rain1b = - drysh_act_aid
	local f1=r(F)
	local p1=r(p)
	outreg2 using raw_table/results_aid_subs1aaf.xls,`append' dec(3) ctitle(`X') addstat("Joint test: num. of dry months + (num. of dry months x BCCT) = 0", `est1', "F-statistic", `f1', "p-value", `p1')
}

local varlist "all_sample poorest_poor_mid poorest_poor poorest"
foreach X of local varlist{
	reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a active_proj drysh_act_aid inactive_proj drysh_inact_aid $ind_controls $actual_weather [aw= iweight] if(`X'==1&d_employ_agric==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
	lincom num_36mths_rain1b+drysh_act_aid
	local est1 = r(estimate)
	test num_36mths_rain1b = - drysh_act_aid
	local f1=r(F)
	local p1=r(p)
	outreg2 using raw_table/results_aid_subs1aaf.xls,`append' dec(3) ctitle(`X') addstat("Joint test: num. of dry months + (num. of dry months x BCCT) = 0", `est1', "F-statistic", `f1', "p-value", `p1')
}


********************************************************************************
* Appendix Table A10: BCCT projects, lowest wealth quintile, by household
* exposure to agriculture (respondent in agriculture; respondent or spouse in
* agriculture; spouse in agriculture and respondent working)
* Output: raw_table/results_ind_aid1.xls
********************************************************************************

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a active_proj drysh_act_aid  $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_f==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
lincom num_36mths_rain1b+drysh_act_aid
local est1 = r(estimate)
test num_36mths_rain1b = - drysh_act_aid
local f1=r(F)
local p1=r(p)
outreg2 using raw_table/results_ind_aid1.xls, `append' dec(3) addstat("Joint test: num. of dry months + (num. of dry months x BCCT) = 0", `est1', "F-statistic", `f1', "p-value", `p1')

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a active_proj drysh_act_aid $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_hh==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
lincom num_36mths_rain1b+drysh_act_aid
local est1 = r(estimate)
test num_36mths_rain1b = - drysh_act_aid
local f1=r(F)
local p1=r(p)
outreg2 using raw_table/results_ind_aid1.xls, `append' dec(3) addstat("Joint test: num. of dry months + (num. of dry months x BCCT) = 0", `est1', "F-statistic", `f1', "p-value", `p1')

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a active_proj drysh_act_aid $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_m==1&woman_work==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
lincom num_36mths_rain1b+drysh_act_aid
local est1 = r(estimate)
test num_36mths_rain1b = - drysh_act_aid
local f1=r(F)
local p1=r(p)
outreg2 using raw_table/results_ind_aid1.xls, `append' dec(3) addstat("Joint test: num. of dry months + (num. of dry months x BCCT) = 0", `est1', "F-statistic", `f1', "p-value", `p1')

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a num_act_proj drysh_num_act_aid $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_f==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
lincom num_36mths_rain1b+drysh_act_aid
local est1 = r(estimate)
test num_36mths_rain1b = - drysh_act_aid
local f1=r(F)
local p1=r(p)
outreg2 using raw_table/results_ind_aid1.xls, `append' dec(3) addstat("Joint test: num. of dry months + (num. of dry months x BCCT) = 0", `est1', "F-statistic", `f1', "p-value", `p1')

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a num_act_proj drysh_num_act_aid $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_hh==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
lincom num_36mths_rain1b+drysh_act_aid
local est1 = r(estimate)
test num_36mths_rain1b = - drysh_act_aid
local f1=r(F)
local p1=r(p)
outreg2 using raw_table/results_ind_aid1.xls, `append' dec(3) addstat("Joint test: num. of dry months + (num. of dry months x BCCT) = 0", `est1', "F-statistic", `f1', "p-value", `p1')

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a num_act_proj drysh_num_act_aid $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_m==1&woman_work==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
lincom num_36mths_rain1b+drysh_act_aid
local est1 = r(estimate)
test num_36mths_rain1b = - drysh_act_aid
local f1=r(F)
local p1=r(p)
outreg2 using raw_table/results_ind_aid1.xls, `append' dec(3) addstat("Joint test: num. of dry months + (num. of dry months x BCCT) = 0", `est1', "F-statistic", `f1', "p-value", `p1')


********************************************************************************
* Appendix Table A11: BCCT robustness
* Panel A: add pre-BCCT upazila covariates
* Panel B: only projects still running at the time of the survey
* Panel C: remove projects implemented in the survey year
* Inputs: data/preBCCT_covariates_final.dta
* Outputs: raw_table/results_aid_rob1.xls, results_aid_rob2.xls, results_aid_rob4.xls
********************************************************************************

drop _merge
merge 1:1 wid_1 using "data/preBCCT_covariates_final.dta"
drop if _merge==2

* Pre-BCCT controls: vulnerability, geographic, and socio-economic covariates
gen vul_index_agric= (vul_cropyd + vul_livestd + vul_ld_agr)/3
gen vul_index_fish = (vul_fishcul + vul_fishcap)/2
gen vul_index_infr = (vul_rail + vul_road)/2

global vul_controls "vul_people_aff vul_index_agric vul_index_fish vul_index_infr pm25_2005"
global geo_controls "ground_slope elevation dist_coast_km dist_road_km"
global eco_controls "log_night log_ndvi log_popd employ_agric employ_secon pop_15to64yrs_percent "

* Panel A
local varlist "poorest_poor_mid poorest_poor poorest"
foreach X of local varlist{
	reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a active_proj drysh_act_aid $ind_controls $actual_weather $vul_controls $geo_controls $eco_controls [aw= iweight] if(`X'==1&d_employ_agric==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
	outreg2 using raw_table/results_aid_rob1.xls,`append' dec(3)
}

* Panel B
gen drysh_act_aid_still = num_36mths_rain1b*active_proj_still
local varlist "poorest_poor_mid poorest_poor poorest"
foreach X of local varlist{
	reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a active_proj_still drysh_act_aid_still $ind_controls $actual_weather [aw= iweight] if(`X'==1&d_employ_agric==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
	outreg2 using raw_table/results_aid_rob2.xls,`append' dec(3)
}

* Panel C
gen drysh_act_b4 = num_36mths_rain1b*active_proj_b4
local varlist "poorest_poor_mid poorest_poor poorest"
foreach X of local varlist{
	reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a active_proj_b4 drysh_act_b4 $ind_controls $actual_weather [aw= iweight] if(`X'==1&d_employ_agric==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
	outreg2 using raw_table/results_aid_rob4.xls,`append' dec(3)
}


********************************************************************************
* Appendix Table A13: Development assistance from other donors
* (AidData geocoded projects within 10 km of the cluster; nine donors)
* Panel A: project dummy; Panel B: number of projects
* Outputs: raw_table/results_aid_wb1a.xls, wb2a.xls, wb3aa.xls, wb3ba.xls
********************************************************************************

gen drysh_act_wb10 = num_36mths_rain1b*wb_active10_proj_still

* Panel A
local varlist "poorest_poor_mid poorest_poor poorest"
foreach X of local varlist{
	reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a wb_active10_proj_still drysh_act_wb10  $ind_controls $actual_weather [aw= iweight] if(`X'==1&d_employ_agric==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
	outreg2 using raw_table/results_aid_wb1a.xls,`append' dec(3)
}

local varlist "poorest_poor_mid poorest_poor poorest"
foreach X of local varlist{
	reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a active_proj drysh_act_aid wb_active10_proj_still drysh_act_wb10  $ind_controls $actual_weather [aw= iweight] if(`X'==1&d_employ_agric==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
	outreg2 using raw_table/results_aid_wb2a.xls,`append' dec(3)
}

* Panel B
gen drysh_num_wb10 = num_36mths_rain1b*wb_num_active10_still
local varlist "poorest_poor_mid poorest_poor poorest"
foreach X of local varlist{
	reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a wb_num_active10_still drysh_num_wb10   $ind_controls $actual_weather [aw= iweight] if(`X'==1&d_employ_agric==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
	outreg2 using raw_table/results_aid_wb3aa.xls,`append' dec(3)
}

local varlist "poorest_poor_mid poorest_poor poorest"
foreach X of local varlist{
	reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a wb_num_active10_still drysh_num_wb10 num_act_proj drysh_num_act_aid   $ind_controls $actual_weather [aw= iweight] if(`X'==1&d_employ_agric==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
	outreg2 using raw_table/results_aid_wb3ba.xls,`append' dec(3)
}


********************************************************************************
* Appendix Table A15: BCCT moderation excluding areas that received all three
* types of assistance (BCCT, BCCRF, and other-donor projects within 10 km)
* Output: raw_table/results_aid_bcctrf.xls
********************************************************************************

* Nobody treated by BCCRF in 2011
gen bccrf_aid_new = bccrf_aid
replace bccrf_aid_new=0 if dhs_year==2011

* Received active BCCT, BCCRF, plus other-donor project within 10 km
gen bcct_bccrf1=0
replace bcct_bccrf1=1 if active_proj==1&bccrf_aid_new==1&wb_active10_proj_still==1

local varlist "poorest_poor_mid poorest_poor poorest"
foreach X of local varlist{
	reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a active_proj drysh_act_aid $ind_controls $actual_weather [aw= iweight] if(`X'==1&d_employ_agric==1&bcct_bccrf1==0),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year)
	outreg2 using raw_table/results_aid_bcctrf.xls,`append' dec(3)
}


********************************************************************************
* Table 11: The impact of BCCT and other active projects on household
* resources and women's outside options
* Outcomes: media, microfinance, transport, earns cash, toilet, electricity
* Sample: agriculture-dependent communities, by wealth
* Output: raw_table/BCCT_mechanism_alt.xls
********************************************************************************

gen newsp = 0
replace newsp = 1 if read_newsp!=0
replace newsp=. if read_newsp==9
replace newsp=. if read_newsp==.

gen media=0
replace media=1 if radio==1|tv==1|newsp==1
replace media=. if radio==.|tv==.|newsp==.

gen transport = 0
replace transport = 1 if bicycle==1|motorcycle==1|car==1
replace transport = . if bicycle==.|motorcycle==.|car==.

erase raw_table/BCCT_mechanism_alt.xls
erase raw_table/BCCT_mechanism_alt.txt

local yvar "media microfin_ind transport earn_cash toilet_share electricity"
local varlist "all_sample poorest_poor_mid poorest_poor poorest"
foreach y of local yvar{
	foreach X of local varlist{
		reghdfe `y' active_proj_still wb_active10_proj_still $ind_controls  $actual_weather [aw= iweight] if(`X'==1&d_employ_agric==1), absorb(district_id mth_int dhs_year distid_svymth distid_svyear)
		outreg2 using raw_table/BCCT_mechanism_alt.xls, `append' dec(3) ctitle(`X' `y')
	}
}


********************************************************************************
* Appendix Table A1: The effects of climate shocks, by age group
* Age groups 15-24, 25-34, 35-44, 45-49; all shocks interacted with the age
* group indicators; age group fixed effects included (no constant)
* Output: raw_table/r2_age_cohort.xls
********************************************************************************

gen age_15_24 = (age >= 15 & age < 25)
gen age_25_34 = (age >= 25 & age < 35)
gen age_35_44 = (age >= 35 & age < 45)
gen age_45_49 = (age >= 45)

foreach a in 15_24 25_34 35_44 45_49 {
    gen rainb_age_`a' = num_36mths_rain1b * age_`a'
}

foreach a in 15_24 25_34 35_44 45_49 {
    gen temp_age_`a' = num_36mths_temp1a * age_`a'
}

foreach a in 15_24 25_34 35_44 45_49 {
    gen raina_age_`a' = num_36mths_rain1a * age_`a'
}

global age_cohorts "age_15_24 age_25_34 age_35_44 age_45_49"
global interactions_rainb "rainb_age_15_24 rainb_age_25_34 rainb_age_35_44 rainb_age_45_49"
global interactions_raina "raina_age_15_24 raina_age_25_34 raina_age_35_44 raina_age_45_49"
global interactions_tempa "temp_age_15_24 temp_age_25_34 temp_age_35_44 temp_age_45_49"

erase raw_table/r2_age_cohort.xls
erase raw_table/r2_age_cohort.txt

local varlist "all_sample d_employ_agric d0_employ_agric poorest_poor_mid poorest_poor poorest"
foreach X of local varlist{
reghdfe att_dv_1 $age_cohorts $interactions_rainb $interactions_raina $interactions_tempa $ind_controls $actual_weather [aw= iweight] if(`X'==1),absorb(district_id mth_int dhs_year distid_svymth distid_svyear) cluster(clusterno_year) nocons

outreg2 using raw_table/r2_age_cohort.xls, append dec(3) ctitle(`X')
}


********************************************************************************
* Appendix Tables A2-A4 add a Hindu indicator to the individual controls
********************************************************************************

gen hindu=0
replace hindu=1 if religion==2
replace hindu=. if religion==.

global ind_controls "age husb_age rural w_educ_primary w_educ_secondary w_educ_tertiary educ_m_primary educ_m_secondary educ_m_tertiary muslim hindu age_firstcoh num5_child"


********************************************************************************
* Appendix Table A2: Drought effects interacted with women's agency measures
* Panel A: agricultural households in the lowest wealth quintile
* Panel B: women employed in agriculture in the lowest wealth quintile
* Outputs: interact_agencyhh.xls, interact_agencyf.xls
********************************************************************************

* Panel A
gen drought_nodecide = num_36mths_rain1b*nodecide

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a nodecide drought_nodecide $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_hh==1),absorb(district_id mth_int dhs_year) cluster(clusterno_year)
lincom num_36mths_rain1b+drought_nodecide
outreg2 using interact_agencyhh.xls,`append' dec(3)

gen drought_decideind = num_36mths_rain1b*decision_index

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a decision_index drought_decideind $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_hh==1),absorb(district_id mth_int dhs_year) cluster(clusterno_year)
lincom num_36mths_rain1b+drought_decideind
outreg2 using interact_agencyhh.xls,`append' dec(3)

gen drought_free = num_36mths_rain1b*alone_healthys

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a alone_healthys drought_free $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_hh==1),absorb(district_id mth_int dhs_year) cluster(clusterno_year)
lincom num_36mths_rain1b+drought_free
outreg2 using interact_agencyhh.xls,`append' dec(3)

gen drought_control = num_36mths_rain1b*wm_control_earnings

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a wm_control_earnings drought_control $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_hh==1),absorb(district_id mth_int dhs_year) cluster(clusterno_year)
lincom num_36mths_rain1b+drought_control
outreg2 using interact_agencyhh.xls,`append' dec(3)

* Panel B
reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a nodecide drought_nodecide $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_f==1),absorb(district_id mth_int dhs_year) cluster(clusterno_year)
lincom num_36mths_rain1b+drought_nodecide
outreg2 using interact_agencyf.xls,`append' dec(3)

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a decision_index drought_decideind $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_f==1),absorb(district_id mth_int dhs_year) cluster(clusterno_year)
lincom num_36mths_rain1b+drought_decideind
outreg2 using interact_agencyf.xls,`append' dec(3)

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a alone_healthys drought_free $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_f==1),absorb(district_id mth_int dhs_year) cluster(clusterno_year)
lincom num_36mths_rain1b+drought_free
outreg2 using interact_agencyf.xls,`append' dec(3)

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a wm_control_earnings drought_control $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_f==1),absorb(district_id mth_int dhs_year) cluster(clusterno_year)
lincom num_36mths_rain1b+drought_control
outreg2 using interact_agencyf.xls,`append' dec(3)


********************************************************************************
* Appendix Table A3: Drought effects interacted with pre-determined women's
* characteristics (age at first marriage; education)
* Panel A: agricultural households in the lowest wealth quintile
* Panel B: women employed in agriculture in the lowest wealth quintile
* Outputs: age_mar1.xls, age_mar2.xls, educ_1.xls, educ_2.xls
********************************************************************************

* Age at first marriage/cohabitation dummy (sample median = 15 years)
gen age_first_med = 0
replace age_first_med=1 if age_firstcoh >=15

gen drought_agefmar_1 = num_36mths_rain1b*age_first_med

* Panel A
reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a age_first_med drought_agefmar_1 $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_hh==1),absorb(district_id mth_int dhs_year) cluster(clusterno_year)
outreg2 using age_mar1.xls, dec(3) ctitle(`X')

* Panel B (median also 15 years in this sample)
reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a age_first_med drought_agefmar_1 $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_f==1),absorb(district_id mth_int dhs_year) cluster(clusterno_year)
outreg2 using age_mar2.xls, dec(3) ctitle(`X')

* Education interactions
gen dr_edu_pri = num_36mths_rain1b*w_educ_primary
gen dr_edu_sec = num_36mths_rain1b*w_educ_secondary
gen dr_edu_ter = num_36mths_rain1b*w_educ_tertiary

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a dr_edu_* $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_hh==1),absorb(district_id mth_int dhs_year) cluster(clusterno_year)
outreg2 using educ_1.xls, dec(3) ctitle(`X')

reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a dr_edu_* $ind_controls $actual_weather [aw= iweight] if(poorest==1&agric_f==1),absorb(district_id mth_int dhs_year) cluster(clusterno_year)
outreg2 using educ_2.xls, dec(3) ctitle(`X')


********************************************************************************
* Appendix Table A4: Drought and upazila-level employment dynamics
* (lowest wealth quintile)
* 2011 upazila-level male non-employment and female employment rates
* interacted with the drought shock in the 2014 and 2017 waves.
* NOTE: this section restructures the sample (drops the 2011 wave) and is
* therefore placed last among the BDHS 2011-2017 exhibits.
********************************************************************************

save "temp.dta", replace

* 2011 upazila-level measures of male non-employment and female employment
keep if dhs_year==2011

gen husb_nowork=(husb_occ==61|husb_occ==62|husb_occ==64|husb_occ==96|husb_occ==98|husb_occ==99)

keep district upazila woman_work husb_nowork iweight
sort upazila
collapse woman_work husb_nowork [aw=iweight], by(upazila)

ren woman_work upa_mean_woman_work
ren husb_nowork upa_mean_husb_nowork

sort upazila
save "work_2011.dta", replace
clear

use "temp.dta"
capture drop _merge
sort upazila
merge upazila using work_2011
keep if _merge==3
drop _merge

* Drop the 2011 wave; estimate on 2014 and 2017
drop if dhs_year==2011

todummy upa_mean_husb_nowork,median
replace d_upa_mean_husb_nowork=. if upa_mean_husb_nowork==.
la var d_upa_mean_husb_nowork "husband no work: above or below average"

todummy upa_mean_woman_work, median
replace d_upa_mean_woman_work=. if upa_mean_woman_work==.
la var d_upa_mean_woman_work "woman works: above or below average"

gen num_36mths_rain1b_husb_nowork=num_36mths_rain1b*d_upa_mean_husb_nowork
gen num_36mths_rain1b_woman_work=num_36mths_rain1b*d_upa_mean_woman_work

* Column 1: interaction with 2011 male non-employment
reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a d_upa_mean_husb_nowork num_36mths_rain1b_husb_nowork $ind_controls $actual_weather [aw= iweight] if(poorest==1),absorb(distid_svymth distid_svyear) cluster(clusterno_year)
test num_36mths_rain1b=num_36mths_rain1b_husb_nowork

* Column 2: interaction with 2011 female employment
reghdfe att_dv_1 num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a d_upa_mean_woman_work num_36mths_rain1b_woman_work $ind_controls $actual_weather [aw= iweight] if(poorest==1),absorb(distid_svymth distid_svyear) cluster(clusterno_year)
test num_36mths_rain1b=num_36mths_rain1b_woman_work


********************************************************************************
* Table 3: The effect of climate shocks on the experience of IPV
* Sample: women employed in agriculture, 2007 BDHS (domestic violence module)
* Input: data/basic_women_2007_final.dta
* Output: draft01_dv1_agricf1.xls
********************************************************************************

clear
use "data/basic_women_2007_final.dta"

* Fixed effects
rename NAME_1 region_1
rename NAME_2 district
egen district_id = group(district)
egen region1 = group(region_1)

* Controls
replace husb_age=. if husb_age>95

gen muslim=0
replace muslim=1 if religion==1
replace muslim=. if religion==.|religion==99

global ind_controls "age husb_age rural w_educ_primary w_educ_secondary w_educ_tertiary educ_m_primary educ_m_secondary educ_m_tertiary muslim age_firstmar num5_child"
gen actual_rain2 = actual_rain^2
global actual_weather "bin_temp_10to15 bin_temp_15to20 bin_temp_25to30 bin_temp_30plus actual_rain actual_rain2"

* Women employed in agriculture
gen agric_f=0
replace agric_f=. if woman_occ==0|woman_occ==999|woman_occ==.
replace agric_f=1 if woman_occ==12|woman_occ==13|woman_occ==14|woman_occ==15

* Dependent variables: experience of physical violence, sexual violence,
* either, and both (domestic violence module weight = dv_weight)
local varlist "dv_physical dv_sexv dv_physex dv_phy_n_sex"
foreach X of local varlist {
reghdfe `X' num_36mths_rain1b num_36mths_rain1a num_36mths_temp1a  $ind_controls $actual_weather [aw= dv_weight] if(agric_f==1),absorb(region_1) cluster(dhs_clust)
outreg2 using draft01_dv1_agricf1.xls,`replace' dec(3)
}

********************************************************************************
* End of file
********************************************************************************
