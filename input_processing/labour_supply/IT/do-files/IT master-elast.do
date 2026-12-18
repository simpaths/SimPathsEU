**************************************************************************
* 			Project: ESPON 
*           EU SILC (IT_2019_a1)
*           Master file using std model plus single adult chidren (split) hhs for Italy 
*           
*           Author: Zhechun He, Daria Popova 
*           Credit: Matteo Richiardi, Francesco Figari   
*           Latest revision: Daria Popova   
************************************************************************
//note: "_indep" means singles are without partner, "_dep" means singles are not real singles, but live with non-flexible partner
//note: wage1:predicted wage for everyone. wage2:predicted wage for non-workers only. In the ls estimation, only wage1 is used.
************************************************************************
clear all
set more off
set type double
set maxvar 30000
set matsize 1000
//version 14 

*directories
global path "D:\Dasha\ESSEX\ESPON 2024\IT\labour_supply"
global do_files "${path}/do-files" 
global do_files_std "${path}/do-files\std singles and couples do files" 
global do_files_adult_ch "${path}/do-files\adult children (split) do files"

/*Save add_partner_variables.ado add_mother_variables.ado and add_father_variables.ado in your ADO directory*/

global local_data "${path}/data" //folder to store data produced
global log "${path}/log"
 
global results_wi "${path}/results\wage imputation" //folder to store wage imputation results and graphs 
global results "${path}/results" //folder to store LS results  

global summary_table "${path}/results/summary_table" //folder to store general summary tables for all models 


**********************************************************************************************

global em_models "${path}/EUROMOD_RELEASES_I6.39+"  //folder with the input, output etc. EUROMOD folders
global em_exe "C:\Program Files\EUROMOD\Executable\EM_ExecutableCaller.exe"  //executable for EUROMOD

global em_original "${em_models}\Input\Original" //EUROMOD original data folder

global em_input "${em_models}\Input\" //EUROMOD input folder
global em_output "${em_models}\Output\"  //EUROMOD output folder

global file_input = "IT_2019_a1"
global file_output="it_2018_std" //here output file is 2018 because 2018 system will be used with the 2019 data (2018 earnings)
global policy_year ="IT_2018"

global impmethod "1" //predicted wages for everyone 
*global impmethod "2" //predicted wages for non-working, observed wages for working  

global n_choices = 5  // 5 choices: no work, plus 4 hours brackets. 

* Set Excel file 

* Info sheet

putexcel set "$results/reg_labourSupplyUtility_IT", sheet("Info") replace
putexcel A1 = ("Description:")
putexcel B1 = ("Regression estimates used by the labour supply process for the following subsamples:")
putexcel B2 = ("1- Single females")
putexcel B3 = ("2- Single males")
putexcel B4 = ("3- Couples with two labour flexible")
putexcel B5 = ("4- Singles with dependent, females")
putexcel B6 = ("5- Singles with dependent, males")
putexcel B7 = ("6- Single adult children, females")
putexcel B8 = ("7- Single adult children, males")

putexcel A10 = ("Notes:")

putexcel A15 =("Last update: 7 April 2025 by Daria Popova")


/*
*=======================================================================
*           std singles and couples
*=======================================================================

//-input and output data in EM
do "$do_files_std\1-input and output data-std model.do"  //for std singles and couples, get wage estimates, impute wages in two ways, run EM

//-target samples
do "$do_files_std\2a-singles sample-std model.do"  //get sample for single and generate the vbls needed for ls (std singles)

do "$do_files_std\2b-couples sample-std model.do"  //get sample for couple and generate the vbls needed for ls (std couples)

//-run EM in preparation for computing elasticity
do "$do_files_std\3a-EM single wage elasticity-std model.do" //run EM to get the ils_dispy for sample of singles resulting from a 10% increase in gross wage (std singles)

do "$do_files_std\3b-EM couple wage elasticity-std model.do" //run EM to get the ils_dispy for sample of couples resulting from a 10% increase in gross wage (std couples)


*=======================================================================
*           single adult children (split hhs)
*=======================================================================

//-input and output data in EM
do "$do_files_adult_ch\1-input and output data-dropped sample.do"  //for adult children, split households, run EM

//-target samples
do "$do_files_adult_ch\2-singles sample-dropped sample.do"  //get sample for single and generate the vbls needed for ls (single adult children)

//-run EM in preparation for computing elasticity
do "$do_files_adult_ch\3-EM single wage elasticity-adult_ch.do" //run EM to get the ils_dispy for sample of singles resulting from a 10% increase in gross wage 


*=======================================================================
*           LS models -clogit - baseline specification 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v1" //folder to store LS results - baseline model with predicted wages for everyone 

global sheet "LS_v1"

do  "$do_files_std\4a-singles_indep_elast-std model.do" //predictors: hhcon_100 hhcon2_10000 leisure leisure2 lei_hhcon_100 fixed_cost

do  "$do_files_std\4b-singles_dep_elast-std model.do" //predictors: hhcon_100 hhcon2_10000 leisure leisure2 lei_hhcon_100 fixc_dgn 

do  "$do_files_std\4c-couples elast-std model.do" //predictors: hhcon_100 hhcon2_10000 leisure sp_leisure leisure2 sp_leisure2 lei_sp_lei lei_hhcon_100 sp_lei_hhcon_100 fixed_cost sp_fixed_cost

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch.do" //predictors: hhcon_100 hhcon2_10000 leisure leisure2 lei_hhcon_100 fixc_dgn


*=======================================================================
*           LS models -clogit - baseline specification 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v2" //folder to store LS results - baseline model with number of months in employment  

global sheet "LS_v2"

do  "$do_files_std\4a-singles_indep_elast-std model - v2.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v2.do"  

do  "$do_files_std\4c-couples elast-std model - v2.do"  

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v2.do" 


*=======================================================================
*           LS models -clogit - baseline specification 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v3" //folder to store LS results - baseline model with predicted wages for everyone and regional dummies

global sheet "LS_v3"

do  "$do_files_std\4a-singles_indep_elast-std model - v3.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v3.do" 

do  "$do_files_std\4c-couples elast-std model - v3.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v3.do" 

*=======================================================================
*           LS models -clogit - baseline specification 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v4" //folder to store LS results - baseline model with predicted wages for everyone and higher education dummies

global sheet "LS_v4"

do  "$do_files_std\4a-singles_indep_elast-std model - v4.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v4.do" 

do  "$do_files_std\4c-couples elast-std model - v4.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v4.do" 



*=======================================================================
*           LS models -clogit - baseline specification 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v5" //folder to store LS results - baseline model with interactions of age with leisure 

global sheet "LS_v5"

do  "$do_files_std\4a-singles_indep_elast-std model - v5.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v5.do" 

do  "$do_files_std\4c-couples elast-std model - v5.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v5.do" 


*=======================================================================
*           LS models -clogit - baseline specification 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v6" //folder to store LS results - baseline model with interactions of age with income 

global sheet "LS_v6"

do  "$do_files_std\4a-singles_indep_elast-std model - v6.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v6.do" 

do  "$do_files_std\4c-couples elast-std model - v6.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v6.do" 



*=======================================================================
*           LS models -clogit - baseline specification 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v7" //folder to store LS results - baseline model with interactions of children with leisure 

global sheet "LS_v7"

do  "$do_files_std\4a-singles_indep_elast-std model - v7.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v7.do" 

do  "$do_files_std\4c-couples elast-std model - v7.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v7.do" 


*=======================================================================
*           LS models -clogit - baseline specification 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v8" //folder to store LS results - baseline model with interactions of children with income  

global sheet "LS_v8"

do  "$do_files_std\4a-singles_indep_elast-std model - v8.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v8.do" 

do  "$do_files_std\4c-couples elast-std model - v8.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v8.do" 



*=======================================================================
*           LS models -clogit - baseline specification 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v9" //folder to store LS results - baseline model with interactions of age and children with leisure 

global sheet "LS_v9"

do  "$do_files_std\4a-singles_indep_elast-std model - v9.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v9.do" 

do  "$do_files_std\4c-couples elast-std model - v9.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v9.do" 


*=======================================================================
*           LS models -clogit - baseline specification 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v10" //folder to store LS results - baseline model with interactions of age and children with leisure + education dummies

global sheet "LS_v10"

do  "$do_files_std\4a-singles_indep_elast-std model - v10.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v10.do" 

do  "$do_files_std\4c-couples elast-std model - v10.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v10.do" 



*=======================================================================
*           LS models -clogit - baseline specification 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v11" //folder to store LS results - baseline model with interactions of age and children with leisure + liwwh

global sheet "LS_v11"

do  "$do_files_std\4a-singles_indep_elast-std model - v11.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v11.do" 

do  "$do_files_std\4c-couples elast-std model - v11.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v11.do" 


*=======================================================================
*           LS models -clogit - baseline specification 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v12" //folder to store LS results - baseline model with interactions of age, children and education dummies with leisure 

global sheet "LS_v12"


do  "$do_files_std\4a-singles_indep_elast-std model - v12.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v12.do" 

do  "$do_files_std\4c-couples elast-std model - v12.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v12.do" 


*=======================================================================
*           LS models -clogit - baseline specification 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v13" //folder to store LS results - baseline model with house ownership dummies 

global sheet "LS_v13"

do  "$do_files_std\4a-singles_indep_elast-std model - v13.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v13.do" 

do  "$do_files_std\4c-couples elast-std model - v13.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v13.do" 

*=======================================================================
*           LS models -clogit - baseline specification 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v14" //folder to store LS results - baseline model with self-rated health dummies  

global sheet "LS_v14"

do  "$do_files_std\4a-singles_indep_elast-std model - v14.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v14.do" 

do  "$do_files_std\4c-couples elast-std model - v14.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v14.do" 



*=======================================================================
*           LS models -clogit - baseline specification without fixed cost 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v15" //folder to store LS results - baseline model without fixed costs 
global sheet "LS_v15"

do  "$do_files_std\4a-singles_indep_elast-std model - v15.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v15.do" 

do  "$do_files_std\4c-couples elast-std model - v15.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v15.do" 


*=======================================================================
*           LS models -clogit - baseline specification without fixed cost 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v16" //folder to store LS results - baseline model without fixed costs + liwwh
global sheet "LS_v16"

do  "$do_files_std\4a-singles_indep_elast-std model - v16.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v16.do" 

do  "$do_files_std\4c-couples elast-std model - v16.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v16.do" 


*=======================================================================
*           LS models -clogit - baseline specification without fixed cost 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v17" //folder to store LS results - baseline model without fixed costs + 40 hours dummy 
global sheet "LS_v17"

do  "$do_files_std\4a-singles_indep_elast-std model - v17.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v17.do" 

do  "$do_files_std\4c-couples elast-std model - v17.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v17.do" 


*=======================================================================
*           LS models -clogit - baseline specification without fixed cost 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v18" //folder to store LS results - baseline model without fixed costs + 40plus hours dummy 
global sheet "LS_v18"

do  "$do_files_std\4a-singles_indep_elast-std model - v18.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v18.do" 

do  "$do_files_std\4c-couples elast-std model - v18.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v18.do" 


*=======================================================================
*           LS models -clogit - baseline specification without fixed cost 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v19" //folder to store LS results - baseline model without fixed costs + 40plus hours dummy + liwwh 
global sheet "LS_v19"

do  "$do_files_std\4a-singles_indep_elast-std model - v19.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v19.do" 

do  "$do_files_std\4c-couples elast-std model - v19.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v19.do" 


*=======================================================================
*           LS models -clogit - baseline specification without fixed cost 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v20" //folder to store LS results - baseline model without fixed costs + 40plus hours dummy + liwwh & liwwh squared
global sheet "LS_v20"

do  "$do_files_std\4a-singles_indep_elast-std model - v20.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v20.do" 

do  "$do_files_std\4c-couples elast-std model - v20.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v20.do" 


*=======================================================================
*           LS models -clogit - baseline specification without fixed cost 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v21" //folder to store LS results - baseline model without fixed costs + 40plus hours dummy + ln_liwwh 
global sheet "LS_v21"

do  "$do_files_std\4a-singles_indep_elast-std model - v21.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v21.do" 

do  "$do_files_std\4c-couples elast-std model - v21.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v21.do" 


*=======================================================================
*           LS models -clogit - baseline specification without fixed cost 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v22" //folder to store LS results - baseline model without fixed costs + 40plus hours dummy + regional dummies   
global sheet "LS_v22"

do  "$do_files_std\4a-singles_indep_elast-std model - v22.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v22.do" 

do  "$do_files_std\4c-couples elast-std model - v22.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v22.do" 


*=======================================================================
*           LS models -clogit - baseline specification without fixed cost 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v23" //folder to store LS results - baseline model without fixed costs + 40plus hours dummy + age abd age sq interacted with leisure   
global sheet "LS_v23"

do  "$do_files_std\4a-singles_indep_elast-std model - v23.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v23.do" 

do  "$do_files_std\4c-couples elast-std model - v23.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v23.do" 


*=======================================================================
*           LS models -clogit - baseline specification without fixed cost 
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_v24" //folder to store LS results - baseline model without fixed costs + 40plus hours dummy + education dummies    
global sheet "LS_v24"

do  "$do_files_std\4a-singles_indep_elast-std model - v24.do" 

do  "$do_files_std\4b-singles_dep_elast-std model - v24.do" 

do  "$do_files_std\4c-couples elast-std model - v24.do" 

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - v24.do" 
*/


*=======================================================================
*           LS models -clogit - baseline specification without fixed cost - final version to be used in the model
*=======================================================================
*These globals have to be updated for the version of the LS model 
global results_ls "${path}/results\LS_final" //folder to store LS results - v20: baseline model without fixed costs + 40plus hours dummy + liwwh & liwwh squared
global sheet "LS_final"

do  "$do_files_std\4a-singles_indep_elast-std model - final.do" //v24 - baseline model without fixed costs + 40plus hours dummy + education dummies

do  "$do_files_std\4b-singles_dep_elast-std model - final.do" //v20 - baseline model without fixed costs + 40plus hours dummy + liwwh & liwwh squared

do  "$do_files_std\4c-couples elast-std model - final.do" //v22 - baseline model without fixed costs + 40plus hours dummy + regional dummies   

do  "$do_files_adult_ch\4-singles_indep_elast-adult_ch - final.do" //v24 - baseline model without fixed costs + 40plus hours dummy + education dummies   



