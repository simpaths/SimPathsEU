/*******************************************************************************
* PROJECT:              SimPaths EU
* DO-FILE NAME:         vars_05_20.do
* DESCRIPTION:          Extracts historical variables from the 2005–2020
*                       EU-SILC panel for the Italian UID
* COUNTRY:              IT
* DATA:                 EU-SILC longitudinal datasets (2005–2020),
*                       constructed using the GESIS Stata scripts:
*                       https://www.gesis.org/gml/european-microdata/eu-silc
* AUTHORS:              Ashley Burdett
* LAST UPDATE:          19 October 2026
********************************************************************************
* NOTES:
*
*   -----------------------------------------------------------------------
*   Purpose
*   -----------------------------------------------------------------------
*
*   This do-file extracts variables from the historical 2005–2020
*   EU-SILC panel for merging into the extended 2005–2023 panel.
*
*   When the EU-SILC longitudinal series was extended, some variables were
*   replaced without being back-coded for earlier years. As the updated setup 
*   files are not available for these historical years, the extended panel 
* 	contains missing values for the affected variables.
*
*   This file provides a workaround by recovering the relevant variables from
*   the earlier 2005–2020 panel, allowing historical information to be retained 
* 	in the extended dataset.
*
*******************************************************************************/

* Collect economic status information from previous panel 
use "$dir_data/${country}-SILC_pooled_all_obs_01_2020.dta", clear 

keep  hid pid year pl030 pl031 rb210 

rename * *_orig
rename  pid_orig pid 
rename  year_orig year 
rename  hid_orig  hid

gsort year hid pid 

drop if year == year[_n-1] & hid == hid[_n-1] & pid == pid[_n-1]  

save "$dir_data/temp_orig_econ_status", replace 


* Collect education information from previous panel 
use "$dir_data/${country}-SILC_pooled_all_obs_01_2020.dta", clear 

keep  hid pid year pe040

rename * *_orig
rename  pid_orig pid 
rename  year_orig year 
rename  hid_orig  hid

gsort year hid pid -pe040_orig 

drop if year == year[_n-1] & hid == hid[_n-1] & pid == pid[_n-1]  

save "$dir_data/temp_orig_edu", replace 


* Collect occupation information 
use "$dir_data/${country}-SILC_pooled_all_obs_01_2020.dta", clear 

keep  hid pid year pl051

rename * *_orig
rename  pid_orig pid 
rename  year_orig year 
rename  hid_orig  hid

save "$dir_data/temp_orig_occu", replace 


* Tidy up 
erase "$dir_data/${country}-SILC_pooled_all_obs_01_2020.dta"

