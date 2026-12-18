**************************************************************************
* 			EU SILC (IT_2019_a1)
*			Labour supply estimation for couples 
************************************************************************
/*
// @@@ SPECIFICATION @@@
Consumption-leisure preferences using a quadratic utility function with fixed costs. 
One model for couples with men and women's  fixed cost, using predicted wages for everyone 
*/

global file_log="${log}/couples_elast-std-simple"
//global n_choices = 5           // 5 choices: no work, plus 4 hours brackets. 					   
global n_draws=100  //modify when computing elasticity100



*Housekeeping
capture log close

log using "$file_log", replace
cd "$local_data"

*=======================================================================
*           estimate hours of work for couples with female and male partners
*   Note: it is fine to use temp_idorigperson2 to be the couple's identifier 
*         as this is cross-sectional data and the partner does not vary
*=======================================================================
use couples_wage$impmethod, clear


global vars "hhcon_100 hhcon2_10000 leisure sp_leisure leisure2 sp_leisure2 lei_sp_lei lei_hhcon_100 sp_lei_hhcon_100 hrs_40plus sp_hrs_40plus" // fixed_cost sp_fixed_cost
************************************************************************************************************************************************
//clogit temp_choicehh $vars , group (temp_idorigperson2)
asclogit temp_choicehh $vars,  case(temp_idorigperson2) alt(temp_seq) casevar(temp_north temp_south_islands) nocons 
*************************************************************************************************************************************************

gen ll = (e(ll)) //gen log likelihood 

eststo couples_wage$impmethod
capture drop sample_couples
gen sample_couples=(e(sample))


//version 13

//////////////////////////////
//output estimation results //
//////////////////////////////
* output labels 
putexcel set "$results/reg_labourSupplyUtility_IT", sheet("Couples") modify
putexcel A1 = "REGRESSOR"
putexcel A2 = "IncomeDiv100"
putexcel A3 = "IncomeSqDiv10000"
putexcel A4 = "MaleLeisure"
putexcel A5 = "FemaleLeisure"
putexcel A6 = "MaleLeisureSq"
putexcel A7 = "FemaleLeisureSq"
putexcel A8 = "MaleLeisure_FemaleLeisure"
putexcel A9 = "MaleLeisure_IncomeDiv100"
putexcel A10 = "FemaleLeisure_IncomeDiv100"
putexcel A11 = "Hrs_40plus_Male"
putexcel A12 = "Hrs_40plus_Female"
putexcel A13 = "North_1"
putexcel A14 = "South_Islands_1"
putexcel A15 = "North_2"
putexcel A16 = "South_Islands_2"
putexcel A17 = "North_3"
putexcel A18 = "South_Islands_3"
putexcel A19 = "North_4"
putexcel A20 = "South_Islands_4"
putexcel A21 = "North_10"
putexcel A22 = "South_Islands_10"
putexcel A23 = "North_11"
putexcel A24 = "South_Islands_11"
putexcel A25 = "North_12"
putexcel A26 = "South_Islands_12"
putexcel A27 = "North_13"
putexcel A28 = "South_Islands_13"
putexcel A29 = "North_14"
putexcel A30 = "South_Islands_14"
putexcel A31 = "North_20"
putexcel A32 = "South_Islands_20"
putexcel A33 = "North_21"
putexcel A34 = "South_Islands_21"
putexcel A35 = "North_22"
putexcel A36 = "South_Islands_22"
putexcel A37 = "North_23"
putexcel A38 = "South_Islands_23"
putexcel A39 = "North_24"
putexcel A40 = "South_Islands_24"
putexcel A41 = "North_30"
putexcel A42 = "South_Islands_30"
putexcel A43 = "North_31"
putexcel A44 = "South_Islands_31"
putexcel A45 = "North_32"
putexcel A46 = "South_Islands_32"
putexcel A47 = "North_33"
putexcel A48 = "South_Islands_33"
putexcel A49 = "North_34"
putexcel A50 = "South_Islands_34"
putexcel A51 = "North_40"
putexcel A52 = "South_Islands_40"
putexcel A53 = "North_41"
putexcel A54 = "South_Islands_41"
putexcel A55 = "North_42"
putexcel A56 = "South_Islands_42"
putexcel A57 = "North_43"
putexcel A58 = "South_Islands_43"
putexcel A59 = "North_44"
putexcel A60 = "South_Islands_44"


putexcel B1 = "COEFFICIENT"
putexcel C1 = "IncomeDiv100"
putexcel D1 = "IncomeSqDiv10000"
putexcel E1 = "MaleLeisure"
putexcel F1 = "FemaleLeisure"
putexcel G1 = "MaleLeisureSq"
putexcel H1 = "FemaleLeisureSq"
putexcel I1 = "MaleLeisure_FemaleLeisure"
putexcel J1 = "MaleLeisure_IncomeDiv100"
putexcel K1 = "FemaleLeisure_IncomeDiv100"
putexcel L1 = "Hrs_40plus_Male"
putexcel M1 = "Hrs_40plus_Female"
putexcel N1 = "North_1"
putexcel O1 = "South_Islands_1"
putexcel P1 = "North_2"
putexcel Q1 = "South_Islands_2"
putexcel R1 = "North_3"
putexcel S1 = "South_Islands_3"
putexcel T1 = "North_4"
putexcel U1 = "South_Islands_4"
putexcel V1 = "North_10"
putexcel W1 = "South_Islands_10"
putexcel X1 = "North_11"
putexcel Y1 = "South_Islands_11"
putexcel Z1 = "North_12"
putexcel AA1 = "South_Islands_12"
putexcel AB1 = "North_13"
putexcel AC1 = "South_Islands_13"
putexcel AD1 = "North_14"
putexcel AE1 = "South_Islands_14"
putexcel AF1 = "North_20"
putexcel AG1 = "South_Islands_20"
putexcel AH1 = "North_21"
putexcel AI1 = "South_Islands_21"
putexcel AJ1 = "North_22"
putexcel AK1 = "South_Islands_22"
putexcel AL1 = "North_23"
putexcel AM1 = "South_Islands_23"
putexcel AN1 = "North_24"
putexcel AO1 = "South_Islands_24"
putexcel AP1 = "North_30"
putexcel AQ1 = "South_Islands_30"
putexcel AR1 = "North_31"
putexcel AS1 = "South_Islands_31"
putexcel AT1 = "North_32"
putexcel AU1 = "South_Islands_32"
putexcel AV1 = "North_33"
putexcel AW1 = "South_Islands_33"
putexcel AX1 = "North_34"
putexcel AY1 = "South_Islands_34"
putexcel AZ1 = "North_40"
putexcel BA1 = "South_Islands_40"
putexcel BB1 = "North_41"
putexcel BC1 = "South_Islands_41"
putexcel BD1 = "North_42"
putexcel BE1 = "South_Islands_42"
putexcel BF1 = "North_43"
putexcel BG1 = "South_Islands_43"
putexcel BH1 = "North_44"
putexcel BI1 = "South_Islands_44"


* output coefficients 
matrix results = r(table)
matrix results = results[1..6,1...]'   //extract the first six rows of results, and then transpose results
putexcel B2 = matrix(results /*, names*/ ) //names nformat(number_d2)  //write in Excel from cell B2 

* output variance-covariance matrix 
matrix results=e(V)
putexcel C2 = matrix(results /*, names*/ ) //names nformat(number_d2)  //write e(V) in Excel from cell C2 


******************
*Predict choices *
******************

*predictions from the model, we store epsilons required for counterfactuals and predicted probabilities
predict double pred_prob 											//predicted probabilities (deterministic)
predict double pred_utility , xb										//deterministic component of utility
sum pred_utility 


/*
*method 1 															
*the highest deterministic utility is chosen
bys temp_idorigperson2: egen double max_utility1=max(pred_utility)		//for each agent var with highest utility 
gen pred_choicehh1=(max_utility1==pred_utility)						//dummy for predicted choices

gen pred_lhw1=lhw if pred_choicehh1==1									//male predicted hours of work pred_lhw
gen pred_sp_lhw1=sp_lhw if pred_choicehh1==1									//female predicted hours of work pred_lhw

bys temp_idorigperson2: egen temp_pred_lhw1=total(pred_lhw1)				//expand pred_lhw to all alternatives
replace pred_lhw1=temp_pred_lhw1									//expand pred_lhw to all alternatives

bys temp_idorigperson2: egen temp_pred_sp_lhw1=total(pred_sp_lhw1)				//expand pred_sp_lhw to all alternatives
replace pred_sp_lhw1=temp_pred_sp_lhw1									//expand pred_sp_lhw to all alternatives
*/

*method 2

*the highest utility=deterministic+stochastic is chosen

set seed 339487731
gen double epsilon2= -log(-log(runiform()))	 						//random draw from an extreme value distribution (required for counterfactual)
gen double pred_utility2= pred_utility+epsilon2 					//utility=deterministic utility+stochastic utility
bys temp_idorigperson2: egen double max_utility2=max(pred_utility2) 		//for each agent highest utility 
gen pred_choicehh2=(max_utility2==pred_utility2) 					//dummy for predicted choices

gen pred_lhw2=lhw if pred_choicehh2==1							//male predicted hours of work
gen pred_sp_lhw2=sp_lhw if pred_choicehh2==1							//female predicted hours of work

bys temp_idorigperson2: egen temp_pred_lhw2=total(pred_lhw2) 				//expand pred_lhw2 to all alternatives
replace pred_lhw2=temp_pred_lhw2 								//expand pred_lhw2 to all alternatives

bys temp_idorigperson2: egen temp_pred_sp_lhw2=total(pred_sp_lhw2) 				//expand pred_sp_lhw2 to all alternatives
replace pred_sp_lhw2=temp_pred_sp_lhw2 								//expand pred_sp_lhw2 to all alternatives


**hours fit (histograms for two genders with 2 utility prediction methods)


*foreach j in 1 2{ //loop begin for utility prediction method 

/////////////////////////////////
///hours fit graph (histogram) //
/////////////////////////////////
twoway (histogram temp_hh_alt if temp_choicehh==1, xlabel(1/25, valuelabel noticks angle(45)) percent width(0.8) color(green)) ///
       (histogram temp_hh_alt if pred_choicehh2==1, percent width(0.8) fcolor(none) lcolor(black)), ///
       legend(order(1 "observed" 2 "predicted")) ///
       subtitle("Couples, both LS flexible") note("(male hours, female hours)")	

	
graph save "$results_ls/couples/his_hoursfit.gph", replace		   
graph export "$results_ls/couples/his_hoursfit_couples.png", as(png) replace



*}  //loop end for utility prediction method

*method 1
//tab pred_lhw1 lhw if temp_choicehh==1 , m  //hours fit confusion matrix
//tab pred_sp_lhw1 sp_lhw if temp_choicehh==1 , m  //hours fit confusion matrix

*method 2	
//tab pred_lhw2 lhw if temp_choicehh==1 , m  //hours fit confusion matrix
//tab pred_sp_lhw2 sp_lhw if temp_choicehh==1 , m  //hours fit confusion matrix


sum ils_dispy hhcon
//save temp_file2_wage2.dta, replace

///////////////////////////////////////
//export estimation results to Excel //
///////////////////////////////////////
//capture erase couples_lslogit.csv
//esttab  couples_wage1 using couples_clogit.csv, replace label cells(b(star fmt(a3)) t(par fmt(2)))
esttab  couples_wage$impmethod using "$results_ls/couples/ls_couples.tex", replace label cells(b(star fmt(3))) stats(ll r2_p N ) nonumbers  ///
collabels(none) ///
title(Labour supply (utility function) estimation: Couples. ///
		Notes: Income in hundreds of Euros. ///
\label{tab:hours-couples}) ///
varlabels(r2_p pseudo-R^2) ///
addnote("*** Results significant at 0.1\%, ** 1\%, * 5\%.") //for writing tex including female and male(including at least three non-zero digits)


esttab  couples_wage$impmethod using "$results_ls/couples/ls_couples.csv", replace label cells(b(star fmt(3))) stats(ll r2_p N ) nonumbers  ///
collabels(none) ///
title(Labour supply (utility function) estimation: Couples. ///
		Notes: Income in hundreds of Euros. ///
\label{tab:hours-couples}) ///
varlabels(r2_p pseudo-R^2) ///
addnote("*** Results significant at 0.1\%, ** 1\%, * 5\%.") //for writing csv including female and male(including at least three non-zero digits)
/////////////////////////////////////////////

*********************
*Marginal utilities *
*********************
capture drop dU_c
capture drop dU_lei*
capture drop dU2_c
capture drop dU2_lei*


     		*-----------------------------------------------------------------
			* First differential of utility w.r.t. disposable income
			*-----------------------------------------------------------------
			gen dU_c=_b[hhcon_100]+2*hhcon_100*_b[hhcon2_10000] +leisure*_b[lei_hhcon_100] +sp_leisure*_b[sp_lei_hhcon_100]
            su dU_c if temp_choicehh==1 &e(sample)
			
			
			*-----------------------------------------------------------------
			* Second differential of utility w.r.t. disposable income
			*-----------------------------------------------------------------
            gen dU2_c=2*_b[hhcon2_10000]
			su dU2_c if temp_choicehh==1 &e(sample)

			*-----------------------------------------------------------------
			* First differential of utility w.r.t. leisure of male partner
			*-----------------------------------------------------------------
			gen double dU_lei_male  =_b[leisure]  +2*leisure   *_b[leisure2]  +hhcon_100*_b[lei_hhcon_100] 
            su dU_lei_male if temp_choicehh==1 &e(sample)
			
			*-----------------------------------------------------------------
			* Second differential of utility w.r.t. leisure of male partner
			*-----------------------------------------------------------------
		    gen dU2_lei_male=2*_b[leisure2]
			su dU2_lei_male if temp_choicehh==1 &e(sample)
			
			
			*-----------------------------------------------------------------
			* First differential of utility w.r.t. leisure of female partner
			*-----------------------------------------------------------------
			gen double dU_lei_female=_b[sp_leisure]+2*sp_leisure*_b[sp_leisure2]+hhcon_100*_b[sp_lei_hhcon_100] 
			su dU_lei_female if temp_choicehh==1 &e(sample)
			
			*-----------------------------------------------------------------
			* Second differential of utility w.r.t. leisure of female partner
			*-----------------------------------------------------------------
		    gen dU2_lei_female=2*_b[sp_leisure2]
			su dU2_lei_female if temp_choicehh==1 &e(sample)



*version 13

/////////////////////////////////
//summary stats for covariates //
/////////////////////////////////
tabstat $vars if e(sample) & temp_choicehh==1, stat(n mean sd min max) save
return list
matlist r(StatTotal)
matrix results = r(StatTotal)'
putexcel set "$results_ls/couples/couple_sum.xlsx", replace
putexcel B3 = matrix(results) //,names)
//display labels for vbls 
local row = 3
foreach x of varlist $vars {
describe `x'
local varlabel : var label `x'
putexcel A`row' = ("`varlabel'")
local row = `row'+1
}

//summary stats for vbls of interest
label variable lhw "male weekly hours of work"
label variable sp_lhw "female weekly hours of work"
label variable temp_d_deh_H "male high education (higher education; deh = 5-6)"
label variable temp_d_deh_M "male middle education (up to post secondary school; deh = 2-4)"
label variable temp_d_deh_L "male low education (up to lower secondary School; deh = 0-1)"
label variable sp_temp_d_deh_H "female high education (higher education; deh = 5-6)"
label variable sp_temp_d_deh_M "female middle education (up to post secondary school; deh = 2-4)"
label variable sp_temp_d_deh_L "female low education (up to lower secondary School; deh = 0-1)"
label variable hhcon "household disposable income"
label variable dag "male age"
label variable sp_dag "female age"
label variable fixed_cost "1(male works)"
label variable sp_fixed_cost "1(female works)"
global vars_long "hhcon hrs_40plus sp_hrs_40plus dag sp_dag temp_mean_age  temp_d_deh_L temp_d_deh_M temp_d_deh_H sp_temp_d_deh_L sp_temp_d_deh_M sp_temp_d_deh_H temp_n_ch* temp_d_ch* temp_north temp_south_islands"
tabstat $vars_long if e(sample) & temp_choicehh==1, stat(n mean sd min max) save
return list
matlist r(StatTotal)
matrix results = r(StatTotal)'
version 13
putexcel set "$results_ls/couples/couple_sum2.xlsx", replace
putexcel A3 = matrix(results,names)
//display labels for vbls 
local row = 4
foreach x of varlist $vars_long {
describe `x'
local varlabel : var label `x'
putexcel A`row' = ("`varlabel'")  //let the labels overwrite the names (making it B`row' can keep names)
local row = `row'+1
}


*export estimation results to tex
//capture erase couples_lslogit.tex
esttab  couples_wage$impmethod using "$results_ls/couples/couples_clogit.tex", replace label cells(b(star fmt(a3)) t(par fmt(2)))


****************
*Elasticities  *
****************
*the highest utility=deterministic+stochastic is chosen
//firstly, append simulated hhcon resulting from an 10% increase of male partners' gross wage
append using "$local_data\sim_couples_110male_output_wage$impmethod"   //get ils_dispy and hhcon resulting from 10% increase of male partners' gross wage
append using "$local_data\sim_couples_110female_output_wage$impmethod"   //get sp_ils_dispy and hhcon resulting from 10% increase of female partners' gross wage
fre sim_flag 


capture drop pred_prob
capture drop de_pred_utility
predict double pred_prob if  sim_flag==0										//predicted probabilities (deterministic)
predict double de_pred_utility if  sim_flag==0, xb										//deterministic component of utility
sum de_pred_utility if  sim_flag==0
//v15 update
//combine the following gender loop with those below
foreach gender in 0 1{  //predict for simulated data, loop begin for gender (for own wage, cross wage elast)
capture drop pred_prob_`gender'wage
capture drop de_pred_utility_`gender'wage
predict double pred_prob_`gender'wage if  sim_flag==1`gender'										//predicted probabilities (deterministic)
predict double de_pred_utility_`gender'wage if  sim_flag==1`gender', xb										//for simulated hhcon, deterministic component of utility
su de_pred_utility_`gender'wage if  sim_flag==1`gender'
//}


capture drop part_* 
capture drop sim_part_*
capture drop in_*
capture drop out_*

set seed 339487731
//v15 update: loop for random draw
//add loop beginning
capture drop hrs_elas_`gender'wage*
capture drop sp_hrs_elas_`gender'wage*
capture drop mean_hrs_elas_`gender'wage
capture drop mean_sp_hrs_elas_`gender'wage

forvalues i = 1/$n_draws {
capture drop epsilon 
capture drop pred_utility
capture drop max_utility
capture drop pred_lhw
capture drop pred_sp_lhw
capture drop temp_pred_lhw
capture drop temp_pred_sp_lhw
*capture drop hrs_elas_`gender'wage_`i'
*capture drop sp_hrs_elas_`gender'wage_`i'

gen double epsilon= -log(-log(runiform()))	 						//random draw from an extreme value distribution (required for counterfactual)
gen double pred_utility= de_pred_utility+epsilon 	if sim_flag==0				//utility=deterministic utility+stochastic utility
//BUG! varlist not allowed
bys temp_idorigperson2: egen double max_utility=max(pred_utility) if sim_flag==0	//for each hh highest utility 
//gen pred_choice2_`gender'=(max_utility2_`gender'==pred_utility2_`gender') 						//dummy for predicted choices
//gen pred_lhw2_`gender'=lhw if pred_choice2_`gender'==1& dgn==`gender'							//predicted hours of work
gen pred_lhw=lhw if max_utility==pred_utility	& sim_flag==0 & pred_utility!=.					//predicted male partners' hours of work (only present in the chosen row)
gen pred_sp_lhw=sp_lhw if max_utility==pred_utility	& sim_flag==0 & pred_utility!=.						//predicted female partners' hours of work (only present in the chosen row)

//replace pred_lhw=0 if pred_lhw==.
//replace pred_sp_lhw=0 if pred_sp_lhw==.

bys temp_idorigperson2: egen temp_pred_lhw=total(pred_lhw) , missing				//expand pred_lhw to all alternatives (missing as 0)
bys temp_idorigperson2: egen temp_pred_sp_lhw=total(pred_sp_lhw) , missing				//expand pred_sp_lhw to all alternatives (missing as 0)

*replace pred_lhw_0=temp_pred_lhw_0 	& pred_lhw_0==.								//expand pred_lhw to all alternatives

capture drop pred_utility_`gender'wage
capture drop max_utility_`gender'wage
capture drop pred_lhw_`gender'wage
capture drop temp_pred_lhw_`gender'wage
capture drop pred_sp_lhw_`gender'wage
capture drop temp_pred_sp_lhw_`gender'wage

//v15 update: predict optimal hours for sim_hhcon
gen double pred_utility_`gender'wage= de_pred_utility_`gender'wage+epsilon 	if sim_flag==1`gender'				//utility=deterministic utility+stochastic utility
bys temp_idorigperson2: egen double max_utility_`gender'wage=max(pred_utility_`gender'wage) if sim_flag==1`gender'	//for each agent highest utility 
//gen pred_choice2_`gender'=(max_utility2_`gender'==pred_utility2_`gender') 						//dummy for predicted choices
//gen pred_lhw2_`gender'=lhw if pred_choice2_`gender'==1& dgn==`gender'							//predicted hours of work
gen pred_lhw_`gender'wage=lhw if max_utility_`gender'wage==pred_utility_`gender'wage &  sim_flag==1`gender'	& pred_utility_`gender'wage!=.						//predicted hours of work (only present in the chosen row)
gen pred_sp_lhw_`gender'wage=sp_lhw if max_utility_`gender'wage==pred_utility_`gender'wage &  sim_flag==1`gender' & pred_utility_`gender'wage!=.							//predicted hours of work (only present in the chosen row)

bys temp_idorigperson2: egen temp_pred_lhw_`gender'wage=total(pred_lhw_`gender'wage) , missing				//expand pred_lhw to all alternatives (missing as 0)
bys temp_idorigperson2: egen temp_pred_sp_lhw_`gender'wage=total(pred_sp_lhw_`gender'wage) , missing				//expand pred_lhw to all alternatives (missing as 0)

*elasticity
gen hrs_elas_`gender'wage_`i'=10*(temp_pred_lhw_`gender'wage-temp_pred_lhw)/temp_pred_lhw if  temp_choicehh==1
gen sp_hrs_elas_`gender'wage_`i'=10*(temp_pred_sp_lhw_`gender'wage-temp_pred_sp_lhw)/temp_pred_sp_lhw if  temp_choicehh==1
//male partner participation
gen part_`gender'wage_`i'=(temp_pred_lhw>0) if  temp_choicehh==1  //dummy of participation (positive working hours) 
gen sim_part_`gender'wage_`i'=(temp_pred_lhw_`gender'wage>0) if  temp_choicehh==1  //simulated dummy of participation (positive working hours)
gen in_`gender'wage_`i'= (sim_part_`gender'wage_`i'-part_`gender'wage_`i'==1) if  temp_choicehh==1  //dummy of switching from 0 hrs to positive hrs due to an increase of gross wage
drop sim_part_`gender'wage_`i' part_`gender'wage_`i'  //save space for Stata
//gen out_`gender'wage_`i'= (sim_part_`gender'wage_`i'-part_`gender'wage_`i'==-1) if  temp_choicehh==1  //dummy of switching from positive hrs to 0 hrs due to an increase of gross wage

//female partner participation
gen sp_part_`gender'wage_`i'=(temp_pred_sp_lhw>0) if  temp_choicehh==1  //dummy of participation (positive working hours) 
gen sp_sim_part_`gender'wage_`i'=(temp_pred_sp_lhw_`gender'wage>0) if  temp_choicehh==1  //simulated dummy of participation (positive working hours)
gen sp_in_`gender'wage_`i'= (sp_sim_part_`gender'wage_`i'-sp_part_`gender'wage_`i'==1) if  temp_choicehh==1  //dummy of switching from 0 hrs to positive hrs due to an increase of gross wage
drop sp_sim_part_`gender'wage_`i' sp_part_`gender'wage_`i'  //save space for Stata
//gen sp_out_`gender'wage_`i'= (sp_sim_part_`gender'wage_`i'-sp_part_`gender'wage_`i'==-1) if  temp_choicehh==1  //dummy of switching from positive hrs to 0 hrs due to an increase of gross wage


}  //loop end for random draw

*Elastisities 
order hrs_elas_`gender'wage_*, last 
egen mean_hrs_elas_`gender'wage=rmean(hrs_elas_`gender'wage_1-hrs_elas_`gender'wage_$n_draws) if  temp_choicehh==1 & sample_couples==1  // male partners' own wage and cross wage hours elasticity (for each obs)

order sp_hrs_elas_`gender'wage_*, last 
egen sp_mean_hrs_elas_`gender'wage=rmean(sp_hrs_elas_`gender'wage_1-sp_hrs_elas_`gender'wage_$n_draws) if  temp_choicehh==1 & sample_couples==1  // male partners' own wage and cross wage hours elasticity (for each obs)

su mean_hrs_elas_`gender'wage if  temp_choicehh==1 & sample_couples==1,d  //summary of ale partners' own wage and cross wage hours elasticity across observations
su sp_mean_hrs_elas_`gender'wage if  temp_choicehh==1 & sample_couples==1,d  //summary of ale partners' own wage and cross wage hours elasticity across observations

}  //loop end for gender


/////////////////////////////////////////
//graph of elasticity for both genders //
/////////////////////////////////////////
twoway (histogram mean_hrs_elas_0wage if temp_choicehh==1 & sample_couples==1 ,  color(green) ) ///
	   (histogram mean_hrs_elas_1wage if temp_choicehh==1 & sample_couples==1, ///
		    fcolor(none) lcolor(black)), legend(order(1 "female" 2 "male" )) ///
		   subtitle("Hours elasticity")
graph export "$results_ls/couples/hrs_elas_couples.png", as(png) replace



///////////////////////////////
//histogram of du/dc, du/dlei//
///////////////////////////////
histogram dU_c if temp_choicehh==1,  fcolor(none) lcolor(black) subtitle("MU wrt income for couples")
		   graph export "$results_ls/couples/dUdc_couple.png", as(png) replace

twoway (histogram dU_lei_female if temp_choicehh==1 ,  color(green) ) ///
		   (histogram dU_lei_male if dgn==1 & temp_choicehh==1, ///
		    fcolor(none) lcolor(black)), legend(order(1 "female in couple" 2 "male in couple" )) ///
		   subtitle("MU wrt leisure")
		   graph export "$results_ls/couples/dUdlei_couple.png", as(png) replace
	   
	   
su dU_c  dU_lei_female dU_lei_male if e(sample) & temp_choicehh==1
su dU2_c dU2_lei_female dU2_lei_male if e(sample) & temp_choicehh==1


///////////////////
//Income deciles //
///////////////////
xtile dec_hhcon = hhcon if sample_couples==1 &temp_choicehh==1, nq(10)  //create decile variable
//own wage elasticity by decile
graph box mean_hrs_elas_1wage sp_mean_hrs_elas_0wage if temp_choicehh==1, ytitle(own wage elasticity) over(dec_hhcon) note("Income decile" ///
"Lines indicate upper adjacent value, 75th percentile, median, 25th percentile, lower adjacent value.") ///
subtitle("Couples, both LS flexible") legend(order(1 "male partner" 2 "female partner" )) 
//graph export own_wage_elas.png, as(png) replace
graph export "$results_ls/couples/wage_elas_couples.png", as(png) replace

//cross wage elasticity by decile
graph box mean_hrs_elas_0wage sp_mean_hrs_elas_1wage, ytitle(cross wage elasticity) over(dec_hhcon) ///
subtitle("cross wage elasticity by income decile") legend(order(1 "male partner" 2 "female partner" ))
graph export "$results_ls/couples/cross_wage_elas.png", as(png) replace

		
///////////////////
///summary stats //
///////////////////
*percent of obs with posititive marginal utilities  
foreach i in dU_c  dU_lei_male dU_lei_female{
gen `i'_positive=(`i'>0)
su `i'_positive if e(sample) & temp_choicehh==1
}
*percent of obs with negative marginal utilities  
foreach i in dU_c dU_lei_male dU_lei_female  {
cap drop `i'_negative
gen `i'_negative=(`i'<0)
sum `i'_negative if sample==1 & temp_choicehh==1 
} 

/////////////////////////////////////////////		
//output to Excel file with summary stats ///
/////////////////////////////////////////////
putexcel set "${summary_table}", sheet(${sheet}) modify	 // , replace 

putexcel A2=("Wage elasticities of hours of work")
putexcel A7=("Couples both LS flexible, women")
putexcel A8=("Couples both LS flexible, men")
mean mean_hrs_elas_0wage if  temp_choicehh==1 & sample_couples==1
putexcel B7=matrix(e(b)')
mean mean_hrs_elas_1wage if  temp_choicehh==1 & sample_couples==1
putexcel B8=matrix(e(b)')

putexcel A11=("% obs with negative marginal utility wrt income")
putexcel A16=("Couples both LS flexible, men and women")
mean dU_c_negative if sample==1 & temp_choicehh==1 
putexcel B16=matrix(e(b)')

putexcel A19=("% obs with negative marginal utility wrt leisure")
putexcel A24=("Couples, male partner")
putexcel A25=("Couples, female partner")
mean dU_lei_male_negative if sample==1 & temp_choicehh==1 
putexcel B24=matrix(e(b)')
mean dU_lei_female_negative if sample==1 & temp_choicehh==1 
putexcel B25=matrix(e(b)')


*log likelihood 
putexcel A28=("Log likelihood")
putexcel A33=("Couples both LS flexible, men and women")
qui mean ll if sample==1 
putexcel B33=matrix(e(b)')


//obs vs predicted wages fit 
putexcel A36=("Mean hours")

putexcel A49=("Couples both LS flexible, men")
putexcel A50=("observed")
putexcel A51=("predicted")
qui mean lhw if temp_choicehh==1
putexcel B50=matrix(e(b)')
qui mean lhw if pred_choicehh2==1
putexcel B51=matrix(e(b)')

putexcel A52=("Couples both LS flexible, women")
putexcel A53=("observed")
putexcel A54=("predicted")
qui mean sp_lhw if temp_choicehh==1
putexcel B53=matrix(e(b)')
qui mean sp_lhw if pred_choicehh2==1
putexcel B54=matrix(e(b)')


log close


