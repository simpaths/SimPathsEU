/*******************************************************************************
* PROJECT:              SimPaths EU
* DO-FILE NAME:         01_prepare_pooled_data_2020_IT.do
* DESCRIPTION:          Constructs the historical 2005–2020 EU-SILC panel
*                       for the Italian UID
* COUNTRY:              Italy (IT)
* DATA:                 EU-SILC longitudinal datasets (2005–2020),
*                       constructed using the GESIS Stata scripts:
*                       https://www.gesis.org/gml/european-microdata/eu-silc
* AUTHORS:              Daria Popova, Ashley Burdett
* LAST UPDATE:          19 October 2026
********************************************************************************
* NOTES:
*
*   -----------------------------------------------------------------------
*   Purpose
*   -----------------------------------------------------------------------
*
*   This do-file constructs the historical 2005–2020 EU-SILC panel using
*   the earlier data structure.
*
*   When the EU-SILC longitudinal series was extended beyond 2020, some
*   variables were revised without being back-coded for earlier years.
*   Consequently, the extended panel does not contain consistent
*   historical information for all variables required to construct
*   economic status. Issue raised with GESIS. 
*
*   This file provides a workaround by reconstructing the 2005-2020 panel from 
*   the earlier EU-SILC datasets.
*
*******************************************************************************/

/********************* LOAD PERSONAL REGISTER (R-FILE) ************************/
* i.e. all people incl children 

use "$dir_eusilc_2020/MasterR", clear
keep if country == "$country" 
drop *_f
sort year uhid upid
count 
save "$dir_data/${country}-SILC_pooled_all_obs_01_2020.dta", replace


/****************** LOAD AND MERGE PERSONAL DATA (P-FILE) *********************/ 
* i.e. people aged 16 and above
use "$dir_eusilc_2020/MasterP", clear
keep if country == "$country"
drop *_f *_i
duplicates drop year upid, force
count 

merge 1:1 year upid uhid using ///
	"$dir_data/${country}-SILC_pooled_all_obs_01_2020.dta", force
fre _merge			
drop if _merge == 1
drop _merge

sort year uhid upid
save "$dir_data/${country}-SILC_pooled_all_obs_01_2020.dta", replace

	
/**************** LOAD AND MERGE HOUSEHOLD REGISTER (D-FILE) ******************/
use "$dir_eusilc_2020/MasterD", clear
keep if country == "$country"
drop *_f
sort year uhid
duplicates drop year uhid, force
count 

merge 1:m year uhid using "$dir_data/${country}-SILC_pooled_all_obs_01_2020.dta"
fre _merge
keep if _merge == 3 
drop _merge		

sort year uhid upid
save "$dir_data/${country}-SILC_pooled_all_obs_01_2020.dta", replace
	
	
/***************** LOAD AND MERGE HOUSEHOLD DATA (H-FILE) *********************/
use "$dir_eusilc_2020/MasterH", clear
keep if country == "$country"
drop *_f *_i
		
duplicates drop year uhid, force
count 

merge 1:m year uhid using "$dir_data/${country}-SILC_pooled_all_obs_01_2020.dta"
fre _merge
keep if _merge == 3
drop _merge

drop db050 
sort year uhid upid

* Label vars
label variable db010 "year"
label variable db020 "country"
label variable db040 "region"
label variable db090 "household cross-sectional weight"

/*********************************** SAVE *************************************/
save "$dir_data/${country}-SILC_pooled_all_obs_01_2020.dta", replace
	

display "Compiled EU-SILC 2005-2020 panel for ${country}!"

