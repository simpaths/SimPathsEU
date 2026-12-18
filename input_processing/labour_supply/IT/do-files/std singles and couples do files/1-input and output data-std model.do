**************************************************************************
* 			Italy EM data (IT_2019_a1.txt data)
*			Labour supply EUROMOD input and output data generation
************************************************************************
*Note: From 25 June 2020, the selection eqn in wage estimation does not include liwwh (work history (length of time in months)
*Note: from 3 July 2020, the definition of flexible for labour supply is changed with the additional condition of not being a pensioner (les!=4).
*=================================================================================
*                    FILE DESCRIPTION
*=================================================================================
/*
This .do file prepares data for labour supply estimation, i.e. generates EUROMOD input and output data.
(1) Household composition adjustment
(2) Assign tags of "temp_singles" (only one flexible worker with or without a partner),"temp_couples" (both partners are flexible workers), 
"temp_not_flexible" (labour supply not_flexible person).
(3) Estimate wages using Heckman selectivity model and assign predicted wages in two ways, i.e. to everyone OR to only non-workers. 
(4) Expand each obs to get labour supply alternatives.
(5) Benefit counterfactual allocations (correction of benefits values).
(6) Run EUROMOD to get post-tax and benefit disposable income.
(7) Split sample to get "singles" and "couples" samples for labour supply estimation.
***************************
// @@@ DATA FILTER -"singles" @@@:

1. "singles" means either 
(1) those who do not have partners (idpartner==0) or 
(2) those whose partners are student or
(3)those whose partners are sick or disabled or 
(4) those whose partners are out of working age (<16 or >75) or 
(5) those whose partners are pensioners.
In essense, for "singles" we only target at the labour supply flexible individuals who satisfy another two criteria below.
2. at working age (dag>=16 & dag <=75), 
3. not student (les!=6), not sick or disabled (les!=8), not being a pensioner (les!=4).

// @@@ DATA FILTER -"couples"@@@:
Both partners in the couples satisfy the flexible worker conditions as defined in "singles".

// @@@ DATA FILTER -"not_flexible"@@@:
Individuals who are neither "singles" nor "couples".

(for labour supply not flexible individuals- "not_flexible")

// @@@ BENEFITS COUNTERFACTUAL ALLOCATION: ASSUMPTION  #1 @@@ 
For the “singles” who has a student partner or sick or disabled partner, the benefits assigned to the student partner 
or the sick or disabled partner are kept and replicated to all choices. 
This point is necessary because EUROMOD accounts for the information of other household members (of the other rows/observations) 
where this is the policy rule. 
For example, 
(i) national insurance contributions are levied on the individual's income. 
That is only the individual's characteristics and earnings matter. 
The circumstances of other household members are irrelevant for the calculations. 
(ii) However, housing benefit or universal credit are calculated based on the family's circumstances and incomes, 
so EUROMOD accounts for that.

(for labour supply flexible individuals- "singles" or "couples")
// @@@ BENEFITS COUNTERFACTUAL ALLOCATION: ASSUMPTION #2(A)  @@@
SIMULATED BENEFITS:
Do not worry about them as EUROMOD calculates
the right amount in all choices, given other variables are set correctly.

// @@@ BENEFITS COUNTERFACTUAL ALLOCATION: ASSUMPTION #2(B1) @@@
BENEFITS NOT SIMULATED, COMPATIBLE WITH A WORKING CONDITION BUT DEPEND ON YEM\LHW:
Set them to zero (Otherwise they are positive only in the observed choice and not modelled in the other choices, 
and this creates a bias in the estimates of the utility function).

// @@@ BENEFITS COUNTERFACTUAL ALLOCATION: ASSUMPTION #2(B2) @@@
BENEFITS NOT SIMULATED, NOT COMPATIBLE WITH A WORKING CONDITION AND DO NOT DEPEND ON YEM\LHW:
Set them euqual to the amount in the observed choice.

// @@@ BENEFITS COUNTERFACTUAL ALLOCATION: ASSUMPTION #2(B3)  @@@
BENEFITS NOT SIMULATED, NOT COMPATIBLE WITH A WORKING CONDITION AND AN INDIVIDUAL RECEIVES THEM IN THE OBSERVED CHOICE (E.G. A DISABILITY BENEFIT):
Exclude this individual from the sample used for labour supply estimates because it means that, in the observed choice, the individual
has some charateristics incompatible with a working condition

// @@@ INCOMES COUNTERFACTUAL ALLOCATION: ASSUMPTION @@@
For workers' counterfacual states, assume all income are employed income or self-employed income depending which is their major income source in actual state; 
If yem=yse in actual state, make all income in counterfactual state to be yem.
For non-workers' counterfactual states, assume income to be employed income) 

// @@@ WAGE IMPUTATION METHOD #wage1 @@@
Using predicted wages for everyone.

// @@@ WAGE IMPUTATION METHOD #wage2 @@@
Using predicted wages for non-workers only.
*/

global file_log="Input_output_data"

global n_choices = 5           // 5 choices: no work, plus 4 hours brackets. 						   
global n_workchoices = $n_choices - 1     // 4 choices with positive supply of hours, 1 choice with 0 hours. 

*IT 2019 hours discretisation 
//female
global min_hours_1_0 = 1		// min hrs for [1,29] 
global min_hours_2_0 = 30		// min hrs for [30,35]
global min_hours_3_0 = 36     // min hrs for [36,39]
global min_hours_4_0 = 40     // min hrs for [40,+∞)
//male
global min_hours_1_1 = 1		// min hrs for [1,35] 
global min_hours_2_1 = 36		// min hrs for [36,39]
global min_hours_3_1 = 40     // min hrs for [40,49]
global min_hours_4_1 = 50     // min hrs for [50,+∞)


/*UK
global min_hours_1 = 6		// min hrs for [6,15] 
global min_hours_2 = 16		// min hrs for [16,25]
global min_hours_3 = 26     // min hrs for [26,35]
global min_hours_4 = 36     // min hrs for [36, inf)


*HU & PL 2018 hours discretisation 
*female
global min_hours_1_0 = 1		// min hrs for [1,39] 
global min_hours_2_0 = 40		// min hrs for [40]
global min_hours_3_0 = 41       // min hrs for [41,+∞)

*male
global min_hours_1_1 = 1		// min hrs for [1,39]  
global min_hours_2_1 = 40		//  min hrs for [40]
global min_hours_3_1 = 41       // min hrs for [41,+∞)
*/

cd "$local_data"
pwd

*version 13
capture log close

log using "$file_log", replace

clear all
set seed 1																//same seed gives same results	

*run "${do_files}/add_original_SILC_vars.do"


//capture confirm file "$em_original/$file_input.txt"				//confirm file exists in folder original
import delimited "$em_original/$file_input.txt", clear delim(tab)	//import data

 
drop *_f  //important! They will mess up the ls alternatives if not dropped here
*=======================================================================
*           Correct anomalies
*=======================================================================
// indviduals aged < 18 in couples
tab dag if dag < 18 & idpartner > 0
replace dag = 18 if dag < 18 & idpartner > 0 /*(3 real changes made)*/

	
	*----------------------------------------------------------------------------------------------------------------
	* Number of children in the household and dummies for presence of children of different age groups. 
	*----------------------------------------------------------------------------------------------------------------
	
	// RMK: these flag names do not follow convention but vbles are then dropped
	gen byte ch = (dag < 18)  // In microsim individuals aged 18+ form a new household
	gen byte ch2 = (dag <= 2)                            
	gen byte ch6 = (dag >= 3 & dag <= 6)                  
	gen byte ch12 = (dag >= 7 & dag <= 12)                
	gen byte ch17 = (dag >= 13 & dag <= 17)               

	sum ch*
	
	sort idhh idperson
	tempfile input
	save `input'

	foreach childgr of varlist ch* {
		noi di  "Children age group: `childgr'", _newline 

		keep if `childgr' == 1
		keep idhh idmother idfather dag 
		gen long temp_parent = idmother  //assign idmother to be temp_parent
		replace temp_parent = idfather if temp_parent == 0  //if no mother, assign idfather as temp_parent
		rename temp_parent idperson
		bysort idperson: gen int temp_n_`childgr' = _N
		bysort idperson: gen int temp_d_`childgr' = (temp_n_`childgr' > 0)
		duplicates drop idperson, force
		drop dag idmother idfather
		sort idhh idperson
		merge m:1 idhh idperson using `input'

		drop if _merge == 1   // these are individuals with no link to a parent (id of parent = 0, which is then transformed in idperson=0, and remain unmatched)
		drop _merge
		recode temp_n_`childgr' (. = 0)
		recode temp_d_`childgr' (. = 0)
		save `input', replace

	} // foreach childgr

    drop ch*
	
	label variable temp_d_ch "1(children aged 0-17)"
	label variable temp_d_ch2 "1(children aged 0-2)"
	label variable temp_d_ch6 "1(children aged 3-6)"
	label variable temp_d_ch12 "1(children aged 7-12)"
	label variable temp_d_ch17 "1(children aged 13-17)"

	
	label variable temp_n_ch "number of children aged 0-17"
	label variable temp_n_ch2 "number of children aged 0-2"
	label variable temp_n_ch6 "number of children aged 3-6"
	label variable temp_n_ch12 "number of children aged 7-12"
	label variable temp_n_ch17 "number of children aged 13-17"
	
	sum temp_d_ch* temp_n_ch* 
	
	
	*----------------------------------------------------------------------------------
	* Assign to each partner the sum of his/her children and his/her partner's children
	* Create dummies for children, by age group
	*----------------------------------------------------------------------------------

	// Problem 1: children variables are attributed only to one parent
	// Problem 2: two partners might have different children variables
	
	// Attribute the same values of the children variables to the partner
	foreach var of varlist temp_n_ch* temp_d_ch* {
		rename `var' partner_`var'
	} 
	
	keep idhh idpartner partner_temp_n_ch* partner_temp_d_ch*
	rename idpartner idperson   // this overwrites the original idperson - used for linkage, vble names have been changed with 'partner' prefix
	sort idhh idperson
	
	// Merge the new dataset with the old one. Now each person has variables both for his/her own kids, and for the partner
	merge m:1 idhh idperson using `input'

	drop if _merge == 1   // these are individuals with no partner (idpartner == 0, now idperson == 0)
	drop _merge
	
	foreach var of varlist temp_n_ch* temp_d_ch* {
		assert `var' != .
		recode partner_`var' (. = 0)
		replace `var' = `var' + partner_`var'  // the variables are summed because, as far as I understand, each kid is preferentially "attached" to the mother, and to the father only if there is no mother id. Hence, the same child cannot be attributed to both parents, so no risk of double counting (I hope).
	} 

	drop partner_temp_n_ch* partner_temp_d_ch*

	egen test = rowtotal(temp_n_ch?*)
	noi di in y "Check number of children: these vbls should be equal" 
	noi compare test temp_n_ch
	assert test == temp_n_ch
	drop test
	
	assert temp_d_ch !=.

*--------------------------------------------------------------------------------------------------------------------------
* Economic status
* 
*--------------------------------------------------------------------------------------------------------------------------
label var les "economic status"
label define temp_lab_les 0 " 0 - Pre-school" 1 " 1 - Farmer" 2 "2 - Employer or self-employed" 3 "3 - Employee" ///
4 "4 - Pensioner" 5 "5 - Unemployed" 6 "6 - Student" 7 "7 - Inactive" 8 "8 - Sick or disabled" 9 "9 - Other"
label values les temp_lab_les

*------------------------------------------------------------
*   Education
*------------------------------------------------------------

label define temp_lab_deh 0 "Not completed Primary" 1 "Primary" 2 "Lower Secondary" 3 "Upper Secondary" 4 "Post Secondary" 5 "Tertiary"
label values deh temp_lab_deh

gen byte temp_d_deh_L = (deh == 0 | deh == 1)
label variable temp_d_deh_L "1(low education (up to lower secondary School; deh = 0-1))"
gen byte temp_d_deh_M = (deh == 2 | deh == 3 | deh == 4)      
label variable temp_d_deh_M "1(middle education (up to post secondary school; deh = 2-4))"
gen byte temp_d_deh_H = (deh == 5)
label variable temp_d_deh_H "1(high education (tertiary school; deh = 5))"

*--------------------------------------------------------------------------------------------------------------------------
* Marital status
* 
*--------------------------------------------------------------------------------------------------------------------------
//DP: dms is useful to distinguish singles and previously partnered, otherwise living with a partner should prevail over civil status  
label var dms "marital status"
label def lab_dms 1 "single" 2 "married" 3 "separated" 4 "divorced" 5 "widowed"
label val dms lab_dms
*marital status dummies
tab dms   
gen partnered=(idpartner>0)
tab2 dms partnered

//Single never married 
gen temp_single=((dms==1) & idpartner==0) //define dummy of single
//gen temp_married=(dms==2)             //define dummy of married (this is not useful when the target is singles)
//gen temp_separated=(dms==3)                //define dummy of separated
//gen temp_divorced=(dms==4)             //define dummy of divorced
//gen temp_widowed=(dms==5)                //define dummy of widowed

//labels
label variable temp_single "single"
//label variable temp_married "married"
//label variable temp_separated "separated"
//label variable temp_divorced "divorced"
//label variable temp_widowed "widowed"


//Cohabiting/married
gen temp_partnered=( idpartner>0)     //(include all those who have a partner in hh)
label variable temp_partnered "partnered (married & partner in hh)"


//Separated / Divorced / Widowed to Previously partnered 
gen temp_pre_partnered=((dms==2|dms==3|dms==4|dms==5) & idpartner==0) //define dummy of previously partnered (this is not useful when the target is singles)
label variable temp_pre_partnered "previously partnered"

tab2 temp_single temp_partnered
tab2 temp_single temp_pre_partnered
tab2 temp_partnered temp_pre_partnered

*--------------------------------------------------------------------------------------------------------------------------
* Regions
* 
*--------------------------------------------------------------------------------------------------------------------------
fre drgn1
/*	drgn1
					
		Freq.	Percent	Valid	Cum.
					
Valid	1	10326	23.84	23.84	23.84
	2	9971	23.02	23.02	46.86
	3	11202	25.86	25.86	72.72
	4	8364	19.31	19.31	92.03
	5	3454	7.97	7.97	100.00
	Total	43317	100.00	100.00	          
*/			
label define temp_lab_region ///
1	"North West" ///
2	"North East" ///
3	"Centre" ///
4	"South" ///
5	"Islands" 
label values drgn1 temp_lab_region

tab drgn1, gen(temp_region)

label variable temp_region1	"North West"
label variable temp_region2	"North East" 
label variable temp_region3	"Centre"
label variable temp_region4 "South" 
label variable temp_region5	"Islands" 		

sum temp_r*

/*--------------------------------------------------------------------------------------------------------------------------
* Health status 
* DP: cannot merge it from EU-SILC because EM data is based on national SILC 
*-------------------------------------------------------------------------------------------------------------------------
merge 1:1 idhh idperson using "temp_dhe.dta"
lab var dhe "Health status - imputed" 
fre dhe 
drop _merge 
stop
*impute missing values
gen dagsq = dag^2
fre dag if missing(dhe) 

*ordered probit model
recode dgn dag dagsq drgn1 (-9=.) , gen (dgn2 dag2 dagsq2 drgn12)
fre dgn2 dag2 dagsq2 drgn12
xi: oprobit dhe i.dgn2 dag2 dagsq ib3.drgn12 if dhe < ., vce(robust)
predict pred_probs1 pred_probs2 pred_probs3 pred_probs4 pred_probs5, pr

*Identify the category with the highest predicted probability
egen max_prob = rowmax(pred_probs1 pred_probs2 pred_probs3 pred_probs4 pred_probs5)
*Impute missing values of dhe based on predicted probabilities
gen imp_dhe = .
replace imp_dhe = 1 if max_prob == pred_probs1
replace imp_dhe = 2 if max_prob == pred_probs2
replace imp_dhe = 3 if max_prob == pred_probs3
replace imp_dhe = 4 if max_prob == pred_probs4
replace imp_dhe = 5 if max_prob == pred_probs5

sum imp_dhe if missing(dhe) & dag>0 & dag<16
sum imp_dhe if !missing(dhe) & dag>0 & dag<16
sum imp_dhe if missing(dhe) & dag>=16
sum imp_dhe if !missing(dhe) & dag>=16

gen dhe_flag = missing(dhe)
lab var dhe_flag "=1 if dhe is imputed"
replace dhe = round(imp_dhe) if missing(dhe)

bys dhe_flag: fre dhe if dag<=16
bys dhe_flag: fre dhe if dag>16 

drop dgn2 dag2 dagsq2 drgn12 _Idgn2_1 pred_probs* max_prob imp_dhe
*/
	
*--------------------------------------------------------------------------------------------------------------------------
* work history
* 
*--------------------------------------------------------------------------------------------------------------------------
/* liwwh： LABOUR MARKET : In work : Work history (length of time in months) Number of months spent in employment*/
replace liwwh =liwwh /12 
label variable liwwh "work history (length of time in years)"

gen liwwh2 = liwwh^2
label variable liwwh2 "work history (length of time in years) squared"

gen ln_liwwh = ln(liwwh + 1)
label variable ln_liwwh "Log work history (length of time in years)"

//social norm?
gen hrs_40=(lhw==40)
label var hrs_40 "1(male's weekly working hours=40)"

gen hrs_40plus=(lhw>=40)
label var hrs_40plus "1(male's weekly working hours>=40)"

//experience variable 
//gen liwwh_0 = (liwwh==0) //zero experience 
gen liwwh_1 = (liwwh>=0 & liwwh<1) //less than a year experience  
gen liwwh_2 = (liwwh>=1 & liwwh<5) //1 to 5 years experience 
gen liwwh_3 = (liwwh>=5) //5+ years experience 
//lab var liwwh_0 "no experience"
lab var liwwh_1 "0-1 years (new entrants)"
lab var liwwh_2 "1-5 years (some experience)"
lab var liwwh_3 "5+ years (highly experienced)"


*------------------------------------------------------------
* Hours worked
*------------------------------------------------------------	
label variable lhw "labour market : hours worked per week"
histogram lhw, percent bin(20)
histogram lhw if dgn==1, percent bin(20)
histogram lhw if dgn==0, percent bin(20)


*lhw discretisation

* chosen hrs bracket
*female hrs bracket
gen byte temp_bracket_0 = 0
replace temp_bracket_0 = 1 if lhw >= $min_hours_1_0 &dgn==0
replace temp_bracket_0 = 2 if lhw >= $min_hours_2_0 &dgn==0
replace temp_bracket_0 = 3 if lhw >= $min_hours_3_0 &dgn==0
replace temp_bracket_0 = 4 if lhw >= $min_hours_4_0 &dgn==0

*male hrs bracket
gen byte temp_bracket_1 = 0
replace temp_bracket_1 = 1 if lhw >= $min_hours_1_1 &dgn==1
replace temp_bracket_1 = 2 if lhw >= $min_hours_2_1 &dgn==1
replace temp_bracket_1 = 3 if lhw >= $min_hours_3_1 &dgn==1
replace temp_bracket_1 = 4 if lhw >= $min_hours_4_1 &dgn==1

//female discretised hrs 
gen temp_lhw_dobs_0=0
replace temp_lhw_dobs_0=20 if temp_bracket_0 == 1
replace temp_lhw_dobs_0=30 if temp_bracket_0 == 2
replace temp_lhw_dobs_0=36 if temp_bracket_0 == 3
replace temp_lhw_dobs_0=40 if temp_bracket_0 == 4

//male discretised hrs 
gen temp_lhw_dobs_1=0
replace temp_lhw_dobs_1=30 if temp_bracket_1 == 1
replace temp_lhw_dobs_1=36 if temp_bracket_1 == 2
replace temp_lhw_dobs_1=40 if temp_bracket_1 == 3
replace temp_lhw_dobs_1=50 if temp_bracket_1 == 4

fre temp_lhw_dobs_0 if dgn==0
fre temp_lhw_dobs_1 if dgn==1

*part-time hours 
gen pt = (lhw> 0 & lhw<.) * (lhw<40)
lab var pt "part-time employed (<40 hours per week)"

*full-time or more hours  
gen ft = (lhw>0 & lhw<.) * (lhw>=40)
lab var ft "full-time employed (>=40 hours per week)"

 
*------------------------------------------------------------
* ln(hourly wage)
*------------------------------------------------------------
//v6: define discritized hours of work as median hours in the choice category 
//update in v7: define discritized hours of work as a particular no. (close to mid-point)
*Update in v6: discritize lhw before generating hourly wages, in order to reduce the "division bias"
* wages	

/*
yem	    employment income
yemtj   Income from Co.co.co
yemxp   Extraordinary payments
yemaj	Employment income - Non taxable components
yempv	Employment income arrears

yse	    Income from self-employment
yseib 	
yseil	Self employment income - patent rights
*/
	

//replace yse = 0 if yse<0
gen temp_y=yem	+ yemtj + yemxp + yemaj + yempv + yse + yseib + yseil //yseev+ysenr+yem+yseib+yseil+yemtj
sum temp_y if temp_y<0 

duplicates report idperson  //count how many unique individuals there are
// 43317  obs

//update 2/2/2021: Note: we do not know the divide of lhw between employment income and self-employed income
//gen temp_obs_wage=temp_y/(lhw*4.3)    //observed wages
replace temp_y=temp_y*12/yemmy if yem>0  //this adjustment magnifies the original total monthly income if yemmy<12 & yem>0
gen temp_obs_wage=temp_y/(lhw*4.3)    //observed wages

*------------------------------------------------------------
* remove outliers of wages (1% and 99% percentiles)
*------------------------------------------------------------	
count if temp_obs_wage==0 &lhw>0
//drop if temp_y==0 & lhw>0  //drop obs who have lhw>0 but temp_y=0
replace lhw=0 if temp_obs_wage==0 //DP: this allows to keep these obs in the sample  
replace temp_obs_wage=. if lhw==0 //(1,311 real changes made, 1,311 to missing)

duplicates report idperson  //count how many unique individuals there are

su temp_obs_wage if lhw>0
su temp_obs_wage if lhw==0 

***Trim wages instead of chopping????
duplicates report idperson
su temp_obs_wage if lhw>0,d
gen keepwage=(inrange(temp_obs_wage, r(p1), r(p99)))   //dummy of temp_obs_wage within 1st-99th percentiles
keep if keepwage==1 |lhw==0   //keep workers with wage within 1st-99th percentiles and non-workers
duplicates report idperson  //count how many unique individuals there are
drop keepwage
/*
centile temp_obs_wage if lhw>0,  centile(1 2 3 4 5 95 96 97 98 99)  
return list
replace temp_obs_wage = `r(c_1)' if temp_obs_wage <= `r(c_1)' & lhw>0
replace temp_obs_wage = `r(c_10)' if temp_obs_wage >= `r(c_10)' & temp_obs_wage != . & lhw>0
*/

su temp_obs_wage if lhw>0 
/* Variable	Obs	Mean	Std. Dev.	Min	Max
					
temp_obs_w~e	19,158	14.36008	11.62121	.2463742	68.1573
*/
/*the mean looks about right. In 2018, Italy's average annual gross salary was €32,450. Assuming a standard full-time work schedule of 40 hours per week over 52 weeks, 
this translates to an approximate gross hourly wage of €15.60.*/

//Now restore temp_y using trimmed version of 
replace temp_y = temp_obs_wage * lhw * 4.3
sum temp_y if temp_y>0
/*

Variable	Obs	Mean	Std. Dev.	Min	Max
					
temp_y	19,158	2324.396	1987.028	21.18818	17584.58

*/

//female ln(wage)
gen temp_lnwage=log(temp_y/(temp_lhw_dobs_0*4.3))	if temp_y>0	&dgn==0	//logarithm of hourly wage (yem: monthly employment income; temp_lhw_dobs: discritized Hours worked per week) 4.3=365/(7*12) 
//male ln(wage)
replace temp_lnwage=log(temp_y/(temp_lhw_dobs_1*4.3))	if temp_y>0	&dgn==1	//logarithm of hourly wage (yem: monthly employment income; temp_lhw_dobs: discritized Hours worked per week) 4.3=365/(7*12) 
label variable temp_lnwage "log(hourly wage)"
sum temp_obs_wage
sum temp_lnwage

//CHECK
assert lhw>0 if temp_y<.
su lhw if lhw<=0 &temp_y>0 //no obs 
//drop if lhw<=0 &temp_y>0 //to eliminate the above outliers
duplicates report idperson  //count how many unique individuals there are

*------------------------------------------------------------
* participation (binary: work and not work)
*------------------------------------------------------------	
gen temp_work=1 if temp_y<. //worker, either employed or self-employed
replace temp_work=0 if temp_y==.   //non-worder
fre temp_work 

*------------------------------------------------------------
* age squared
*------------------------------------------------------------
label variable dag "age"
	
gen temp_age2=dag^2 
label variable temp_age2 "age^2"

*------------------------------------------------------------
* household size
*------------------------------------------------------------
gen sizecount=1
bysort idhh:egen temp_hhsize=total(sizecount)
label variable temp_hhsize "household size"
drop sizecount

*-------------------------------------------------------------------------------
* Equivalence scale 
*-------------------------------------------------------------------------------
* equivalised hh size 
sort idhh
cap drop child_14
gen child_14=(dag<=14)
bysort idhh : egen n_child_14 = total(child_14) 
cap drop temp_eq_scale
cap gen temp_eq_scale=1+0.5*(temp_hhsize-n_child_14-1)+0.3*n_child_14
sum temp_hhsize temp_eq_scale
drop child_14

*------------------------------------------------------------
* Earnings/incomes of other individuals living in the same hh
*------------------------------------------------------------

// Earnings of other individuals living in the same hh (excluding earnings of the individual for which we calculate the wage equation)
bysort idhh: egen temp_oth_earn = sum(temp_y)
replace temp_oth_earn = temp_oth_earn - temp_y // excluding earnings of the individual
replace temp_oth_earn = 0 if temp_oth_earn<0 | temp_oth_earn==. 
replace temp_oth_earn = temp_oth_earn / 100
sum temp_oth_earn 

// Other Income of all individuals living in the same hh not depending on the work decision of the individual for which we calculate the wage equation
gen temp_ym=yiy	+ ypt + ypr + yot + ypp- xmp + poa + phl + pdi + psu
sum temp_ym  

bysort idhh: egen temp_oth_inc = sum(temp_ym)
replace temp_oth_inc=0 if temp_oth_inc<0
replace temp_oth_inc = temp_oth_inc / 100
sum temp_oth_inc 

* equivalise  
gen temp_eqoth_earn = temp_oth_earn / temp_eq_scale
gen temp_eqoth_inc = temp_oth_inc / temp_eq_scale
gen temp_eqoth_earn2  = temp_eqoth_earn ^2 
gen temp_eqoth_inc2 = temp_eqoth_inc ^2 
sum temp_eq*

gen temp_ln_eqoth_earn = ln(temp_eqoth_earn +1)
gen temp_ln_eqoth_inc = ln(temp_eqoth_inc +1)
sum temp_ln*

*=======================================================================
*           Target samples classification
*           
*=======================================================================
*keep working age people only (aged 16-75)
gen temp_workage=(dag>=16 & dag <=75)   		//dummy of working age (aged 16 to 75)
count if temp_workage==1

//@@@ DATA FILTER -"singles" @@@
add_partner_variables "les temp_workage dag" 
sum partner_*

gen temp_p_student=(partner_les==6) //dummy of having a student partner
label variable temp_p_student "1(with a student partner)"

gen temp_p_sick_dis=(partner_les==8) //dummy of having a sick or disabled partner
label variable temp_p_sick_dis "1(with a sick or disabled partner)"

gen temp_p_pensioner=(partner_les==4) //dummy of having partner being a pensioner (updated 3 July 2020)
label variable temp_p_sick_dis "1(with a pensioner partner)"

gen temp_p_workage=(partner_temp_workage==1) //dummy of having a partner with working age (aged 16-75)

gen temp_p_elderly=(partner_dag>=70) //dummy of having a partner aged 70 or above
label variable temp_p_elderly "1(with partner aged 70+)"

drop partner_les partner_temp_workage partner_dag

*--------------------------------------------------------------------------------------------------------------------------
* Inclusion in the "singles" sample: single member in the household, working age, not student (les!=6),  not sick or disabled (les!=8), not pensioner (les!=4)
* Note: temp_singles includes two mutually exclulsive groups: temp_singles_indep and temp_singles_dep
*--------------------------------------------------------------------------------------------------------------------------
//(updated 3 July 2020):les!=4 (not pensioner)
//update 16/2/2021 (idpartner>0&(temp_p_student==1|temp_p_sick_dis==1|temp_p_workage==0|temp_p_pensioner==1))
gen byte temp_singles = ((idpartner==0|(idpartner>0&(temp_p_student==1|temp_p_sick_dis==1|temp_p_workage==0|temp_p_pensioner==1))) & temp_workage == 1  & les != 6 & les != 8 & les != 4)  //dummy of target sample
//gen byte temp_singles = ((idpartner==0|temp_p_student==1|temp_p_sick_dis==1|temp_p_workage==0|temp_p_pensioner==1) & temp_workage == 1  & les != 6 & les != 8 & les != 4)  //dummy of target sample

label variable temp_singles "flag: Heckman sample (singles, working age, not student, not sick or disabled, not pensioner )"

tab les temp_singles
qui count if temp_singles==1
noi di in y "Target sample singles: number of observations, i.e  singles at working age, not student (les!=6), not sick or disabled (les!=8), not pensioner (les!=4): " r(N)  //Notice they can be of any marital status
//  11902 obs 
*Note that here the definition of "singles" is either those with no partners (not the same as marital status), or with a student partner or sick or disabled partner or out-of-working-age partner
tab les if temp_singles==1

*--------------------------------------------------------------------------------------------------------------------------
* Inclusion in the "singles_indep" sample: single member in the household, working age, not student (les!=6),  not sick or disabled (les!=8), not pensioner (les!=4)
* 
*--------------------------------------------------------------------------------------------------------------------------
gen temp_singles_indep=(idpartner==0 & temp_workage == 1  & les != 6 & les != 8 & les != 4)
label variable temp_singles "flag: Heckman sample (singles, working age, not student, not sick or disabled, not pensioner )"
duplicates report idperson  //count how many unique individuals there are

*--------------------------------------------------------------------------------------------------------------------------
* Inclusion in the "singles_dep" sample: within work age, not student (les!=6),  not sick or disabled (les!=8), not pensioner (les!=4),
*                                      with a partner who is student, sick or disabled, or out of working age 
* 
*--------------------------------------------------------------------------------------------------------------------------
//gen temp_singles_dep=(idpartner>0&(temp_p_student==1|temp_p_sick_dis==1|temp_p_workage==0) & temp_workage == 1  & les != 6 & les != 8 & les != 4)
gen temp_singles_dep=(idpartner>0&(temp_p_student==1|temp_p_sick_dis==1|temp_p_workage==0|temp_p_pensioner==1) & temp_workage == 1  & les != 6 & les != 8 & les != 4)  //update 16/2/2021
label variable temp_singles "flag: Heckman sample (with non-flexible partner, working age, not student, not sick or disabled, not pensioner )"
tab les if temp_singles_dep==1
//double check temp_singles includes two mutually exclulsive groups: temp_singles_indep and temp_singles_dep
assert temp_singles==temp_singles_indep+temp_singles_dep


//@@@ DATA FILTER -"couples" @@@
*--------------------------------------------------------------------------------------------------------------------------
* Inclusion in the sample: individuals in couples with both partners at working age, not student (les!=6),  not sick or disabled (les!=8)
* (Both partners are flexible in labour supply)
*--------------------------------------------------------------------------------------------------------------------------
//(updated 3 July 2020):les!=4 (not pensioner)
gen byte temp_couples = (idpartner>0 & temp_p_student==0 & temp_p_sick_dis==0 & temp_p_workage==1 &temp_p_pensioner==0 & temp_workage == 1  & les != 6 & les != 8& les != 4)  //dummy of target sample for "couples"
label variable temp_couples "flag: Heckman sample (couples, working age, not student, sick or disabled, not pensioner)"
tab les temp_couples
qui count if temp_couples==1
noi di in y "Target sample couples: number of observations, i.e  couples at working age, not student (les!=6), not sick or disabled (les!=8), not pensioner (les!=4): " r(N)  //Notice they can be of any marital status
tab les if temp_couples==1
tab dms	if temp_couples==1


//@@@ DATA FILTER -"not_flexible" @@@
gen temp_not_flexible=(temp_singles==0 &temp_couples==0)

tab lhw if temp_not_flexible==1
assert temp_singles+temp_couples+temp_not_flexible==1  //check the 3 categories are exclusive
su temp_singles_indep temp_singles_dep temp_couples temp_not_flexible
duplicates report idperson  //count how many unique individuals there are

//check hours of work 
fre temp_lhw_dobs_0 if dgn==0 & temp_couples ==1 //25.65% with zero hours 
fre temp_lhw_dobs_1 if dgn==1 & temp_couples ==1 //3.21% with zero hours

fre temp_lhw_dobs_0 if dgn==0 & temp_singles_indep==1 //15.73% with zero hours 
fre temp_lhw_dobs_1 if dgn==1 & temp_singles_indep==1 //8.68% with zero hours

fre temp_lhw_dobs_0 if dgn==0 & temp_singles_dep==1 //65.24% with zero hours 
fre temp_lhw_dobs_1 if dgn==1 & temp_singles_dep==1 // 7.85% with zero hours
/*​In 2019, Italy's economic inactivity rates among individuals aged 15 to 64 were as follows:​
Males: Approximately 26.3%​
Females: Approximately 45.3%​
The data looks about right*/

save beforeheckman,replace

*------------------------------------------------------------
* Heckman wage equations for male and female, respectively
*------------------------------------------------------------	
use beforeheckman,clear
//drop if temp_obs_wage<14 & lhw>0  

duplicates report idperson  //count how many unique individuals there are

* dgn: female 0, male 1
*Assumption: people don't distinguish being employed and self-employed when making both participation choices and hours of work choices
	label variable temp_d_ch "1(children aged 0-17)"
	label variable temp_d_ch2 "1(children aged 0-2)"
	label variable temp_d_ch6 "1(children aged 3-6)"
	label variable temp_d_ch12 "1(children aged 7-12)"
	label variable temp_d_ch17 "1(children aged 13-17)"

	
	label variable temp_n_ch "number of children aged 0-17"
	label variable temp_n_ch2 "number of children aged 0-2"
	label variable temp_n_ch6 "number of children aged 3-6"
	label variable temp_n_ch12 "number of children aged 7-12"
	label variable temp_n_ch17 "number of children aged 13-17"
		
//add interactions of education with age 
gen temp_int_dehH_dag = temp_d_deh_H*dag 
gen temp_int_dehM_dag = temp_d_deh_M*dag 
gen temp_int_dehL_dag = temp_d_deh_L*dag 
lab var temp_int_dehH_dag "high education*age"
lab var temp_int_dehM_dag "medium education*age"
lab var temp_int_dehL_dag "low education*age"
	
//Add occupational class dummies =A collapsed versin of ISCO = skill level 
/*LABOUR MARKET : Occupation (ISCO 1-Digit)
 0 Armed forces
 1 Senior officials and managers
 2 Professionals
 3 Technicians and associate professionals
 4 Clerks
 5 Service and sales workers
 6 Skilled agricultural
 7 Craft and trades workers
 8 Plant and machine operators
 9 Elementary  occupations
 -1 Not Applicable*/
recode loc (1/2 = 4) (3=3) (4/8=2) (9=1) (0=0) (10=0) (-1=0), gen(loc2)
lab var loc2 "Occupation (skill level) - 4 categories + never worked" 
cap label define loc2  4 "level 4" 3 "level 3" 2 "level 2" 1 "level 1" 0 "never worked"
label values loc2 loc2 
fre loc2
gen temp_loc2_0 =(loc2==0)	
gen temp_loc2_1 =(loc2==1)
gen temp_loc2_2 =(loc2==2)	
gen temp_loc2_3 =(loc2==3)	
gen temp_loc2_4 =(loc2==4)
replace temp_lnwage=. if loc2==0	
lab var temp_loc2_1 "skill level 1 (ISCO 9)"
lab var temp_loc2_2 "skill level 2 (ISCO 4-8)"
lab var temp_loc2_3 "skill level 3 (ISCO 3)"
lab var temp_loc2_4 "skill level 4 (ISCO 1-2)"

bysort deh: sum temp_obs_wage
bysort loc2: sum temp_obs_wage

*health status dummies
*tab dhe, gen (temp_dhe_)

* citizenship 
/*
DEMOGRAPHIC : Citizenship (Cittadinanza)
 1: This country (Questo paese)
 2: other EU (Altri paesi EU)
 3: Other (Altri)*/
tab dcz, gen (temp_dcz_)
lab var temp_dcz_1 "This country"
lab var temp_dcz_2 "Other EU"
lab var temp_dcz_3 "Other"
 
//////////////////////////////////////////// 
/*Run wage regression for the whole sample*/
////////////////////////////////////////////

foreach gender in 0 1{ //beginning of gender loop 
//local gender=0 //for debugging
capture drop temp_lnw_`gender' 
capture drop temp_heckman_`gender'
capture drop temp_u_`gender'
capture drop temp_wage_`gender'


*****************************************************************************************************************************************************
    local covariates "dag temp_age2 temp_loc2_2 temp_loc2_3 temp_loc2_4 ln_liwwh temp_region1 temp_region2 temp_region3 temp_region4 temp_dcz_1 temp_dcz_2 temp_ln_eqoth_earn temp_ln_eqoth_inc"  //liwwh liwwh2 
	local selection "temp_single temp_pre_partnered dag temp_age2 temp_n_ch temp_d_ch2 temp_loc2_2 temp_loc2_3 temp_loc2_4 ln_liwwh temp_region1 temp_region2 temp_region3 temp_region4 temp_dcz_1 temp_dcz_2 temp_ln_eqoth_earn temp_ln_eqoth_inc" //  liwwh liwwh2
	
	//temp_n_ch2 temp_n_ch6 temp_n_ch12  
	//temp_n_ch temp_d_ch2   
	
/*	local covariates "dag temp_age2  temp_d_deh_M temp_d_deh_H temp_int_dehM_dag temp_int_dehH_dag liwwh temp_region1 temp_region2 temp_region3 temp_region4 temp_dcz_1 temp_dcz_2" 
	local selection "temp_single temp_pre_partnered temp_n_ch temp_d_ch2 dag temp_age2 temp_d_deh_M temp_d_deh_H temp_int_dehM_dag temp_int_dehH_dag liwwh temp_region1 temp_region2 temp_region3 temp_region4 temp_dcz_1 temp_dcz_2" 
*/		
heckman temp_lnwage `covariates' if dgn==`gender' & temp_not_flexible==0,	///
select(`selection')  twostep
*******************************************************************************************************************************************************

****************
*output tables *
****************
version 13																

matrix results = r(table)
matrix results = results[1..6,1...]'   //extract the first six rows of results, and then transpose results
if (`gender' == 0){
putexcel set "$results_wi/all/wage", sheet("female wage") replace
}
else{
putexcel set "$results_wi/all/wage", sheet("male wage") modify
}
*putexcel set gender`gender'_wages, replace
putexcel A3 = matrix(results, names) //names nformat(number_d2)  //write estimates in Excel from cell A3 (Stata 13)
//putexcel A3 = matrix(results), names nformat(number_d2)  //write in Excel from cell A3 (Stata 15)
putexcel A45=("sigma")
putexcel B45=(e(sigma))

putexcel A46=("rho")
putexcel B46=(e(rho))

//predicted log wage
predict temp_lnw_`gender', ycon                //predict logwage (ycon option: expected value of the dependent variable conditional on the dependent variable being observed)
gen temp_heckman_`gender'=( e(sample)==1)
			                    
sum temp_lnwage temp_lnw_`gender' if e(sample) & temp_lnwage != . // RMK: average predicted on observed only 
sum temp_lnwage temp_lnw_`gender' if e(sample) // RMK: average predicted on all 
			                    
sum temp_lnwage temp_lnw_`gender' if e(sample) & temp_lnwage != . // RMK: average predicted on observed only 
sum temp_lnwage temp_lnw_`gender' if e(sample) // RMK: average predicted on all 

//R^2
predict temp_lnw2_`gender' if e(sample), ycon
corr temp_lnwage temp_lnw2_`gender' if e(sample)
putexcel A48=("R^2")  
putexcel B48=(r(rho)^2)  //R^2 of wage eqn
gen temp_R2_lnwage_`gender'=r(rho)^2  //store this variable for writing to tex later
 
//RMSE of wage eqn
gen double temp_u_`gender' = temp_lnwage - temp_lnw_`gender' if e(sample)
sum temp_u_`gender'

putexcel A47=("RMSE of wage eqn")  
putexcel B47=(r(sd))  //sd of the residuals of wage eqn

global heckmanwage "`covariates'"
global heckmanselection "`covariates' temp_single temp_pre_partnered  temp_n_ch temp_d_ch2"

macro list heckmanwage
//display labels for covariates of wage eqn & label for the dependent variable temp_lnwage (log(hourly wage))
global n_wagevars: word count $heckmanwage   //count the number of vars in list $heckmanwage

local row = 4
foreach x of varlist $heckmanwage{
describe `x'
local varlabel : var label `x'
putexcel B`row' = ("`varlabel'")
describe temp_lnwage
local ylabel: var label temp_lnwage
putexcel A`row' = ("`ylabel'")
local row = `row'+1
}
//for _cons
describe temp_lnwage
local ylabel: var label temp_lnwage
local n_wagevars=4+$n_wagevars
putexcel A`n_wagevars'= ("`ylabel'")


//display labels for covariates of selection eqn
macro list heckmanselection
local row = 4+$n_wagevars+1  //"+1" because need to leave a cell for _cons for the wage eqn
foreach x of varlist $heckmanselection {
describe `x'
local varlabel : var label `x'
putexcel B`row' = ("`varlabel'")

local row = `row'+1
}

//put in variance-covariance matrix of heckman
matrix results=e(V)
if (`gender' == 0){
putexcel set "$results_wi/all/wage_eV", sheet("female wage e(V)") replace
}
else{
putexcel set "$results_wi/all/wage_eV", sheet("male wage e(V)") modify
}
putexcel A3 = matrix(results, names) //names nformat(number_d2)  //write e(V) in Excel from cell A3 (Stata 13)

//display labels for e(V) matrix 
//Labels on the Excel rows (for e(V))
//-labels of covariates for wage eqn
local row = 5
foreach x of varlist $heckmanwage {
describe `x'
local varlabel : var label `x'
putexcel B`row' = ("`varlabel'")
local ylabel: var label temp_lnwage
putexcel A`row' = ("`ylabel'")
local row = `row'+1
}
//-(put the label of "temp_lnwage" for _cons in wage eqn)
local ylabel: var label temp_lnwage
local row=5+$n_wagevars
putexcel A`row'= ("`ylabel'")

//-labels of covariates for selection eqn
local row = 5+$n_wagevars+1  //"+1" because need to leave a cell for _cons for the wage eqn
foreach x of varlist $heckmanselection {
describe `x'
local varlabel : var label `x'
putexcel B`row' = ("`varlabel'")
local row = `row'+1
}

//Labels on the Excel columns (for e(V))
//-labels of covariates for wage eqn

local col=3
foreach x of varlist $heckmanwage {
describe `x'
local varlabel : var label `x'
excelcol `col'   //Convert a column index into a name of an Excel column (e.g. 3->C)
local colname `r(column)'    //`colname'is now the name of Excel column
putexcel B`row' = ("`varlabel'")
local ylabel: var label temp_lnwage
putexcel `colname'3 = ("`ylabel'")
putexcel `colname'4 = ("`varlabel'")
local col = `col'+1
}
//-(put the label of "temp_lnwage" for _cons in wage eqn)
local ylabel: var label temp_lnwage
local col=3+$n_wagevars
excelcol `col'   //Convert a column index into a name of an Excel column (e.g. 3->C)
local colname `r(column)'    //`colname'is now the name of Excel column
putexcel `colname'3= ("`ylabel'")
//-labels of covariates for selection eqn

local col=3+$n_wagevars+1  //"+1" because need to leave a cell for _cons for the wage eqn
foreach x of varlist $heckmanselection {
describe `x'
local varlabel : var label `x'
excelcol `col'   //Convert a column index into a name of an Excel column (e.g. 3->C)
local colname `r(column)'    //`colname'is now the name of Excel column
putexcel `colname'4 = ("`varlabel'")
local col = `col'+1
}
//for e(v) matrix row, put "_cons" as the last covariate for selection eqn (strangely, without this, the last covariate label will be the last covariate of the wage eqn, in this case "Northern Ireland". this does not happen in column labels)
//Also strangely, the following commands do not work if I put them before displaying labels for e(V) columns
if (`gender' == 0){
putexcel set "$results_wi/all/wage_eV", sheet("female wage e(V)") modify
}
else{
putexcel set "$results_wi/all/wage_eV", sheet("male wage e(V)") modify
}
global n_selectionvars: word count $heckmanselection   //count the number of vars in list $heckmanselection
local n_selectionvars=5+$n_wagevars+1+$n_selectionvars
putexcel B`n_selectionvars'= ("_cons")
estimates save heckman_`gender',replace  //to save .ster files
eststo heckman_`gender'
estadd scalar R2=temp_R2_lnwage_`gender'
//esttab heckman_`gender' using s_heckman_`gender'.csv, replace  label cells(b(fmt(20)) t(par fmt(2))) plain   //for simulation (plain, including all digits)
esttab heckman_`gender' using heckman_`gender'.csv, replace label cells(b(star fmt(3)) t(par fmt(2))) stats(R2 N) //for writing csv (including at least three non-zero digits)
if (`gender' == 0){
esttab heckman_`gender' using heckman_women.tex, replace label cells(b(star fmt(3)) t(par fmt(2))) stats(R2 N) ///
title(Determinants of hourly wages, women aged 16-75. Source: Our elaboration on EUROMOD 2019 input data for Italy (EU-SILC)\label{tab:wage-F}) //for writing tex(including at least three non-zero digits)
}
else{
esttab heckman_`gender' using heckman_men.tex, replace label cells(b(star fmt(3)) t(par fmt(2))) stats(R2 N) ///
title(Determinants of hourly wages, men aged 16-75. Source: Our elaboration on EUROMOD 2019 input data for Italy (EU-SILC)\label{tab:wage-M}) //for writing tex(including at least three non-zero digits)
}

//capture drop R2
*anti-log transformation
//	gen double temp_u_`gender' = temp_lnwage - temp_lnw_`gender' if e(sample)  //this line was moved forward when entering Excel of RMSE
sum temp_u_`gender'

gen temp_wage_`gender' = exp(temp_lnw_`gender' + rnormal(0,r(sd)))  // to avoid retransformation bias


} //end of gender loop


esttab  heckman_1 heckman_0 using "$results_wi/all/heckman_10.tex", replace label cells(b(star fmt(3))) stats(R2 N) nonumbers mtitles("Men" "Women") ///
collabels(none) ///
title(Determinants of hourly wages, men and women aged 16-75. Source: Our elaboration on EUROMOD 2019 input data for Italy ///
\label{tab:wage-MF}) ///
addnote("*** Results significant at 0.1\%, ** 1\%, * 5\%.") //for writing tex including female and male(including at least three non-zero digits)

esttab  heckman_1 heckman_0 using "$results_wi/all/heckman_10.csv", replace label cells(b(star fmt(3))) stats(R2 N) nonumbers mtitles("Men" "Women") ///
title(Determinants of hourly wages, men and women aged 16-75. Source: Our elaboration on EUROMOD 2019 input data for Italy ///
\label{tab:wage-MF}) ///
collabels(none) ///
addnote("*** Results significant at 0.1\%, ** 1\%, * 5\%.") //for writing csv including female and male(including at least three non-zero digits)

gen temp_heckman=temp_heckman_0  //dummy of being included in the Heckman sample for female
replace temp_heckman=temp_heckman_1 if dgn==1  //dummy of being included in the Heckman sample for male

*=======================================================================
*           wage imputations
*=======================================================================

*------------------------------------------------------------
* // @@@ WAGE IMPUTATION METHOD #wage1 @@@
* make predicted wage=yivwg for everyone
*------------------------------------------------------------	

replace yivwg=temp_wage_0 if dgn==0   	     //For female, make predicted wage=yivwg (yivwg: name for predicted hourly wage in Euromod)
replace yivwg=temp_wage_1 if dgn==1   	     //For male, make predicted wage=yivwg (yivwg: name for predicted hourly wage in Euromod)

recode yivwg (.=-1)												//not-wages as -1

su temp_obs_wage yivwg if temp_work==1 & temp_heckman==1& yivwg!=-1
bysort dgn:su temp_obs_wage yivwg if temp_work==1 & temp_heckman==1 & yivwg!=-1

bysort dgn:su temp_obs_wage yivwg if temp_work==1 & temp_heckman==1 & yivwg!=-1 & temp_obs_wage<14 



*********************************************
* Graph of predicted wage vs. observed wage *
*********************************************
**************
*scatterplot *
**************
foreach gender in 0 1 { //beginning of gender loop 
    twoway (scatter yivwg temp_obs_wage if dgn==`gender' & temp_heckman_`gender'==1 & yivwg!=.) (line temp_obs_wage temp_obs_wage if dgn==`gender') 
    graph export "$results_wi/all/wages_scatter_`gender'.png", as(png) replace
	
************    
*histogram *
************    
if (`gender' == 0) {
    twoway ///
    (histogram temp_obs_wage if dgn==`gender' & temp_heckman_`gender'==1 & temp_obs_wage != . & temp_obs_wage<100, ///
        percent color(green) start(0) width(1)) ///
    (histogram yivwg if dgn==`gender' & temp_heckman_`gender'==1 & temp_obs_wage != .& yivwg<100, ///
        percent fcolor(none) lcolor(black) start(0) width(1)) ///
    , legend(order(1 "observed" 2 "predicted")) ///
      subtitle("Women") ///
      ytitle("percent") ///
      xtitle("hourly wage, Euros") ///
      xscale(range(0 100))
}
else {
    twoway ///
    (histogram temp_obs_wage if dgn==`gender' & temp_heckman_`gender'==1 & temp_obs_wage != .& temp_obs_wage<100, ///
        percent color(green) start(0) width(1)) ///
    (histogram yivwg if dgn==`gender' & temp_heckman_`gender'==1 & temp_obs_wage != .& yivwg<100, ///
        percent fcolor(none) lcolor(black) start(0) width(1)) ///
    , legend(order(1 "observed" 2 "predicted")) ///
      subtitle("Men") ///
      ytitle("percent") ///
      xtitle("hourly wage, Euros") ///
      xscale(range(0 100))
}
graph export "$results_wi/all/obs_wage_`gender'.png", as(png) replace
 } //end of gender loop

 
duplicates report 

save afterheckman,replace

///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////// 
/*Decision: run wage regression separately for low and high earners so the below code for the whole sample is coded out*/
/////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
/*Average hourly wage: ~€15.20 per hour.
Minimum hourly wage: Between €7 to €9 per hour, depending on the sector.
*/

histogram temp_obs_wage if deh<3, percent
histogram temp_obs_wage if deh>=3, percent

histogram temp_obs_wage if loc2==1, percent
histogram temp_obs_wage if loc2==2, percent
histogram temp_obs_wage if loc2==3, percent
histogram temp_obs_wage if loc2==4, percent

histogram temp_obs_wage , percent
histogram temp_obs_wage if temp_obs_wage<10, percent
histogram temp_obs_wage if temp_obs_wage>=10, percent

//low wages group
gen group1 = .
replace group1 = 1 if temp_obs_wage>0 & temp_obs_wage<10
replace group1 = 0 if temp_obs_wage==.
fre group1

//high wages group 
gen group2 = . 
replace group2 = 1 if temp_obs_wage>=10 & temp_obs_wage<. 
replace group2 = 0 if temp_obs_wage==.
fre group2  

gen nonworking = temp_obs_wage==.  
fre group1 group2 nonworking 

histogram temp_obs_wage if group1<., percent
histogram temp_obs_wage if group2<., percent
 
****************************************************************************************************************
*** 1) Heckman estimated on the sub-sample of individuals with low wages   
****************************************************************************************************************
foreach gender in 0 1{ //loop for women and men 
*local gender=0 //for debugging
capture drop temp_lnw_`gender'_group1 
capture drop temp_heckman_`gender'_group1
capture drop temp_u_`gender'_group1
capture drop temp_wage_`gender'_group1

************************************************************************************************************************************************************
    local covariates "dag temp_age2 temp_loc2_2 temp_loc2_3 temp_loc2_4 ln_liwwh temp_region1 temp_region2 temp_region3 temp_region4 temp_dcz_1 temp_dcz_2 temp_ln_eqoth_earn temp_ln_eqoth_inc"  //liwwh liwwh2 
	local selection "temp_single temp_pre_partnered dag temp_age2 temp_n_ch temp_d_ch2 temp_loc2_2 temp_loc2_3 temp_loc2_4 ln_liwwh temp_region1 temp_region2 temp_region3 temp_region4 temp_dcz_1 temp_dcz_2 temp_ln_eqoth_earn temp_ln_eqoth_inc" //  liwwh liwwh2
	
	//temp_n_ch2 temp_n_ch6 temp_n_ch12  

	/*local covariates "dag temp_age2  temp_d_deh_M temp_d_deh_H temp_int_dehM_dag temp_int_dehH_dag liwwh temp_region1 temp_region2 temp_region3 temp_region4 temp_dcz_1 temp_dcz_2" 
	local selection "temp_single temp_pre_partnered temp_n_ch temp_d_ch2 dag temp_age2 temp_d_deh_M temp_d_deh_H temp_int_dehM_dag temp_int_dehH_dag liwwh temp_region1 temp_region2 temp_region3 temp_region4 temp_dcz_1 temp_dcz_2" 
	*/
	
	heckman temp_lnwage `covariates' if dgn==`gender' & temp_not_flexible==0 & group1<.,	///
select(`selection')  twostep
************************************************************************************************************************************************************

****************
*output tables *
****************
version 13																

matrix results = r(table)
matrix results = results[1..6,1...]'   //extract the first six rows of results, and then transpose results
if (`gender' == 0){
putexcel set "$results_wi/wage", sheet("female wage_group1") replace
}
else{
putexcel set "$results_wi/wage", sheet("male wage_group1") modify
}
*putexcel set hu_gender`gender'_wages, replace
putexcel A3 = matrix(results, names) //names nformat(number_d2)  //write estimates in Excel from cell A3 (Stata 13)
//putexcel A3 = matrix(results), names nformat(number_d2)  //write in Excel from cell A3 (Stata 15)
putexcel A45=("sigma")
putexcel B45=(e(sigma))

putexcel A46=("rho")
putexcel B46=(e(rho))

////////////////////////////////////////predicted log wage////////////////////////////////////////////////////////////////////////////////////////////////////////////////
predict temp_lnw_`gender'_group1, ycon     //predict logwage (ycon option: expected value of the dependent variable conditional on the dependent variable being observed)
gen temp_heckman_`gender'_group1=( e(sample)==1)
			                    
sum temp_lnwage temp_lnw_`gender'_group1 if e(sample) & temp_lnwage != . // RMK: average predicted on observed only 
sum temp_lnwage temp_lnw_`gender'_group1 if e(sample) // RMK: average predicted on all 
			                    
gen double temp_u_`gender'_group1 = temp_lnwage - temp_lnw_`gender'_group1 if e(sample)
sum temp_u_`gender'_group1

//////////////////////////////////////predicted probability of being employed////////////////////////////////////////////////////////////////////////////////////////////// 
* Predict the linear prediction (xbsel) from the selection equation
predict xbsel_`gender'_group1, xbsel
*Convert the linear prediction into a probability of being employed using the normal CDF
gen temp_pr_`gender'_group1 = normal(xbsel_`gender'_group1)
sum temp_pr_`gender'_group1 if e(sample)
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

putexcel A47=("RMSE of wage eqn")  
putexcel B47=(r(sd))  //sd of the residuals of wage eqn

global heckmanwage "`covariates'"
global heckmanselection "`selection'"

macro list heckmanwage
//display labels for covariates of wage eqn & label for the dependent variable temp_lnwage (log(hourly wage))
global n_wagevars: word count $heckmanwage   //count the number of vars in list $heckmanwage

local row = 4
foreach x of varlist $heckmanwage{
describe `x'
local varlabel : var label `x'
putexcel B`row' = ("`varlabel'")
describe temp_lnwage
local ylabel: var label temp_lnwage
putexcel A`row' = ("`ylabel'")
local row = `row'+1
}
//for _cons
describe temp_lnwage
local ylabel: var label temp_lnwage
local n_wagevars=4+$n_wagevars
putexcel A`n_wagevars'= ("`ylabel'")


//display labels for covariates of selection eqn
macro list heckmanselection
local row = 4+$n_wagevars+1  //"+1" because need to leave a cell for _cons for the wage eqn
foreach x of varlist $heckmanselection {
describe `x'
local varlabel : var label `x'
putexcel B`row' = ("`varlabel'")

local row = `row'+1
}


//put in variance-covariance matrix of heckman
matrix results=e(V)
if (`gender' == 0){
putexcel set "$results_wi/wage_eV", sheet("female wage e(V)_group1") replace
}
else{
putexcel set "$results_wi/wage_eV", sheet("male wage e(V)_group1") modify
}
putexcel A3 = matrix(results, names) //names nformat(number_d2)  //write e(V) in Excel from cell A3 (Stata 13)

//display labels for e(V) matrix 
//Labels on the Excel rows (for e(V))
//-labels of covariates for wage eqn
local row = 5
foreach x of varlist $heckmanwage {
describe `x'
local varlabel : var label `x'
putexcel B`row' = ("`varlabel'")
local ylabel: var label temp_lnwage
putexcel A`row' = ("`ylabel'")
local row = `row'+1
}
//-(put the label of "temp_lnwage" for _cons in wage eqn)
local ylabel: var label temp_lnwage
local row=5+$n_wagevars
putexcel A`row'= ("`ylabel'")

//-labels of covariates for selection eqn
local row = 5+$n_wagevars+1  //"+1" because need to leave a cell for _cons for the wage eqn
foreach x of varlist $heckmanselection {
describe `x'
local varlabel : var label `x'
putexcel B`row' = ("`varlabel'")
local row = `row'+1
}

//Labels on the Excel columns (for e(V))
//-labels of covariates for wage eqn

local col=3
foreach x of varlist $heckmanwage {
describe `x'
local varlabel : var label `x'
excelcol `col'   //Convert a column index into a name of an Excel column (e.g. 3->C)
local colname `r(column)'    //`colname'is now the name of Excel column
putexcel B`row' = ("`varlabel'")
local ylabel: var label temp_lnwage
putexcel `colname'3 = ("`ylabel'")
putexcel `colname'4 = ("`varlabel'")
local col = `col'+1
}
//-(put the label of "temp_lnwage" for _cons in wage eqn)
local ylabel: var label temp_lnwage
local col=3+$n_wagevars
excelcol `col'   //Convert a column index into a name of an Excel column (e.g. 3->C)
local colname `r(column)'    //`colname'is now the name of Excel column
putexcel `colname'3= ("`ylabel'")
//-labels of covariates for selection eqn

local col=3+$n_wagevars+1  //"+1" because need to leave a cell for _cons for the wage eqn
foreach x of varlist $heckmanselection {
describe `x'
local varlabel : var label `x'
excelcol `col'   //Convert a column index into a name of an Excel column (e.g. 3->C)
local colname `r(column)'    //`colname'is now the name of Excel column
putexcel `colname'4 = ("`varlabel'")
local col = `col'+1
}
//for e(v) matrix row, put "_cons" as the last covariate for selection eqn (strangely, without this, the last covariate label will be the last covariate of the wage eqn, in this case "Northern Ireland". this does not happen in column labels)
//Also strangely, the following commands do not work if I put them before displaying labels for e(V) columns
if (`gender' == 0){
putexcel set "$results_wi/wage_eV", sheet("female wage e(V)_group1") modify 
}
else{
putexcel set "$results_wi/wage_eV", sheet("male wage e(V)_group1") modify
}
global n_selectionvars: word count $heckmanselection   //count the number of vars in list $heckmanselection
local n_selectionvars=5+$n_wagevars+1+$n_selectionvars
putexcel B`n_selectionvars'= ("_cons")
estimates save "$results_wi/heckman_`gender'_group1",replace  //to save .ster files


eststo heckman_`gender'_group1
//esttab heckman_`gender' using s_heckman_`gender'.csv, replace  label cells(b(fmt(20)) t(par fmt(2))) plain   //for simulation (plain, including all digits)
esttab heckman_`gender'_group1 using "$results_wi/heckman_`gender'_group1.csv", replace label cells(b(star fmt(a3)) t(par fmt(2)))  //for writing (including at least three non-zero digits)

*anti-log transformation
//	gen double temp_u_`gender' = temp_lnwage - temp_lnw_`gender' if e(sample)  //this line was moved forward when entering Excel of RMSE
sum temp_u_`gender'_group1

gen temp_wage_`gender'_group1 = exp(temp_lnw_`gender'_group1 + rnormal(0,r(sd)))  // to avoid retransformation bias

//R^2
predict temp_lnw2_`gender'_group1 if e(sample), ycon
corr temp_lnwage temp_lnw2_`gender'_group1 if e(sample)
putexcel A48=("R^2")  
putexcel B48=(r(rho)^2)  //R^2 of wage eqn
gen temp_R2_lnwage_`gender'_group1=r(rho)^2  //store this variable for writing to tex later

estadd scalar R2=temp_R2_lnwage_`gender'_group1

}

//esttab heckman_0 heckman_1 using heckman_01.csv, replace label cells(b(star fmt(a3)) t(par fmt(2)))  //for writing (including at least three non-zero digits)
esttab  heckman_1_group1 heckman_0_group1 using "$results_wi/heckman_10_group1.tex", replace label cells(b(star fmt(3))) stats(R2 N) nonumbers mtitles("Men" "Women") ///
collabels(none) ///
title(Determinants of hourly wages, men and women aged 16-75 (group 1: low wages). Source: Our elaboration on PL EU-SILC input data for 2019 ///
\label{tab:wage-MF}) ///
addnote("*** Results significant at 0.1\%, ** 1\%, * 5\%.") //for writing tex including female and male(including at least three non-zero digits)

esttab  heckman_1_group1 heckman_0_group1 using "$results_wi/heckman_10_group1.csv", replace label cells(b(star fmt(3))) stats(R2 N) nonumbers mtitles("Men" "Women") ///
title(Determinants of hourly wages, men and women aged 16-75 (group 1: low wages). Source: Our elaboration on PL EU-SILC input data for 2019 ///
\label{tab:wage-MF}) ///
collabels(none) ///
addnote("*** Results significant at 0.1\%, ** 1\%, * 5\%.") //for writing csv including female and male(including at least three non-zero digits)

//dummy of being included in the Heckman sample
gen     temp_heckman_group1=temp_heckman_0_group1 if dgn==0 & group1<.   
replace temp_heckman_group1=temp_heckman_1_group1 if dgn==1 & group1<.   


***********************************************************************************************************
*** 2) Heckman estimated on the sub-sample of individuals with high wages  
***    Wage equation controls for lagged wage
***********************************************************************************************************
foreach gender in 0 1{ //loop for women and men 
*local gender=0 //for debugging
capture drop temp_lnw_`gender'_group2 
capture drop temp_heckman_`gender'_group2
capture drop temp_u_`gender'_group2
capture drop temp_wage_`gender'_group2


************************************************************************************************************************************************************
    local covariates "dag temp_age2 temp_loc2_2 temp_loc2_3 temp_loc2_4 ln_liwwh temp_region1 temp_region2 temp_region3 temp_region4 temp_dcz_1 temp_dcz_2 temp_ln_eqoth_earn temp_ln_eqoth_inc"  //liwwh liwwh2 
	local selection "temp_single temp_pre_partnered dag temp_age2 temp_n_ch temp_d_ch2 temp_loc2_2 temp_loc2_3 temp_loc2_4 ln_liwwh temp_region1 temp_region2 temp_region3 temp_region4 temp_dcz_1 temp_dcz_2 temp_ln_eqoth_earn temp_ln_eqoth_inc" //  liwwh liwwh2
	
	//temp_n_ch2 temp_n_ch6 temp_n_ch12  
		
	/*local covariates "dag temp_age2  temp_d_deh_M temp_d_deh_H temp_int_dehM_dag temp_int_dehH_dag liwwh temp_region1 temp_region2 temp_region3 temp_region4 temp_dcz_1 temp_dcz_2" 
	local selection "temp_single temp_pre_partnered temp_n_ch temp_d_ch2 dag temp_age2 temp_d_deh_M temp_d_deh_H temp_int_dehM_dag temp_int_dehH_dag liwwh temp_region1 temp_region2 temp_region3 temp_region4 temp_dcz_1 temp_dcz_2" 
	*/	
	heckman temp_lnwage `covariates' if dgn==`gender' & temp_not_flexible==0 & group2<.,	///
select(`selection')  twostep
************************************************************************************************************************************************************


****************
*output tables *
****************
version 13																

matrix results = r(table)
matrix results = results[1..6,1...]'   //extract the first six rows of results, and then transpose results
if (`gender' == 0){
putexcel set "$results_wi/wage", sheet("female wage_group2") modify
}
else{
putexcel set "$results_wi/wage", sheet("male wage_group2") modify
}
*putexcel set hu_gender`gender'_wages, replace
putexcel A3 = matrix(results, names) //names nformat(number_d2)  //write estimates in Excel from cell A3 (Stata 13)
//putexcel A3 = matrix(results), names nformat(number_d2)  //write in Excel from cell A3 (Stata 15)
putexcel A45=("sigma")
putexcel B45=(e(sigma))

putexcel A46=("rho")
putexcel B46=(e(rho))

//////////////////////////////////////predicted log wage//////////////////////////////////////////////////////////////////////////////////////////////////////////////////
predict temp_lnw_`gender'_group2, ycon     //predict logwage (ycon option: expected value of the dependent variable conditional on the dependent variable being observed)
gen temp_heckman_`gender'_group2=( e(sample)==1)
			                    
sum temp_lnwage temp_lnw_`gender'_group2 if e(sample) & temp_lnwage != . // RMK: average predicted on observed only 
sum temp_lnwage temp_lnw_`gender'_group2 if e(sample) // RMK: average predicted on all 
			                    
gen double temp_u_`gender'_group2 = temp_lnwage - temp_lnw_`gender'_group2 if e(sample)
sum temp_u_`gender'_group2

//////////////////////////////////////predicted probability of being employed////////////////////////////////////////////////////////////////////////////////////////////// 
* Predict the linear prediction (xbsel) from the selection equation
predict xbsel_`gender'_group2, xbsel
*Convert the linear prediction into a probability of being employed using the normal CDF
gen temp_pr_`gender'_group2 = normal(xbsel_`gender'_group2)
sum temp_pr_`gender'_group2 if e(sample)
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

putexcel A47=("RMSE of wage eqn")  
putexcel B47=(r(sd))  //sd of the residuals of wage eqn

global heckmanwage "`covariates'"
global heckmanselection "`selection'"

macro list heckmanwage
//display labels for covariates of wage eqn & label for the dependent variable temp_lnwage (log(hourly wage))
global n_wagevars: word count $heckmanwage   //count the number of vars in list $heckmanwage

local row = 4
foreach x of varlist $heckmanwage{
describe `x'
local varlabel : var label `x'
putexcel B`row' = ("`varlabel'")
describe temp_lnwage
local ylabel: var label temp_lnwage
putexcel A`row' = ("`ylabel'")
local row = `row'+1
}
//for _cons
describe temp_lnwage
local ylabel: var label temp_lnwage
local n_wagevars=4+$n_wagevars
putexcel A`n_wagevars'= ("`ylabel'")


//display labels for covariates of selection eqn
macro list heckmanselection
local row = 4+$n_wagevars+1  //"+1" because need to leave a cell for _cons for the wage eqn
foreach x of varlist $heckmanselection {
describe `x'
local varlabel : var label `x'
putexcel B`row' = ("`varlabel'")

local row = `row'+1
}


//put in variance-covariance matrix of heckman
matrix results=e(V)
if (`gender' == 0){
putexcel set "$results_wi/wage_eV", sheet("female wage e(V)_group2") modify
}
else{
putexcel set "$results_wi/wage_eV", sheet("male wage e(V)_group2") modify
}
putexcel A3 = matrix(results, names) //names nformat(number_d2)  //write e(V) in Excel from cell A3 (Stata 13)

//display labels for e(V) matrix 
//Labels on the Excel rows (for e(V))
//-labels of covariates for wage eqn
local row = 5
foreach x of varlist $heckmanwage {
describe `x'
local varlabel : var label `x'
putexcel B`row' = ("`varlabel'")
local ylabel: var label temp_lnwage
putexcel A`row' = ("`ylabel'")
local row = `row'+1
}
//-(put the label of "temp_lnwage" for _cons in wage eqn)
local ylabel: var label temp_lnwage
local row=5+$n_wagevars
putexcel A`row'= ("`ylabel'")

//-labels of covariates for selection eqn
local row = 5+$n_wagevars+1  //"+1" because need to leave a cell for _cons for the wage eqn
foreach x of varlist $heckmanselection {
describe `x'
local varlabel : var label `x'
putexcel B`row' = ("`varlabel'")
local row = `row'+1
}

//Labels on the Excel columns (for e(V))
//-labels of covariates for wage eqn

local col=3
foreach x of varlist $heckmanwage {
describe `x'
local varlabel : var label `x'
excelcol `col'   //Convert a column index into a name of an Excel column (e.g. 3->C)
local colname `r(column)'    //`colname'is now the name of Excel column
putexcel B`row' = ("`varlabel'")
local ylabel: var label temp_lnwage
putexcel `colname'3 = ("`ylabel'")
putexcel `colname'4 = ("`varlabel'")
local col = `col'+1
}
//-(put the label of "temp_lnwage" for _cons in wage eqn)
local ylabel: var label temp_lnwage
local col=3+$n_wagevars
excelcol `col'   //Convert a column index into a name of an Excel column (e.g. 3->C)
local colname `r(column)'    //`colname'is now the name of Excel column
putexcel `colname'3= ("`ylabel'")
//-labels of covariates for selection eqn

local col=3+$n_wagevars+1  //"+1" because need to leave a cell for _cons for the wage eqn
foreach x of varlist $heckmanselection {
describe `x'
local varlabel : var label `x'
excelcol `col'   //Convert a column index into a name of an Excel column (e.g. 3->C)
local colname `r(column)'    //`colname'is now the name of Excel column
putexcel `colname'4 = ("`varlabel'")
local col = `col'+1
}
//for e(v) matrix row, put "_cons" as the last covariate for selection eqn (strangely, without this, the last covariate label will be the last covariate of the wage eqn, in this case "Northern Ireland". this does not happen in column labels)
//Also strangely, the following commands do not work if I put them before displaying labels for e(V) columns
if (`gender' == 0){
putexcel set "$results_wi/wage_eV", sheet("female wage e(V)_group2") modify
}
else{
putexcel set "$results_wi/wage_eV", sheet("male wage e(V)_group2") modify
}
global n_selectionvars: word count $heckmanselection   //count the number of vars in list $heckmanselection
local n_selectionvars=5+$n_wagevars+1+$n_selectionvars
putexcel B`n_selectionvars'= ("_cons")
estimates save "$results_wi/heckman_`gender'_group2",replace  //to save .ster files


eststo heckman_`gender'_group2
//esttab heckman_`gender' using s_heckman_`gender'.csv, replace  label cells(b(fmt(20)) t(par fmt(2))) plain   //for simulation (plain, including all digits)
esttab heckman_`gender'_group2 using "$results_wi/heckman_`gender'_group2.csv", replace label cells(b(star fmt(a3)) t(par fmt(2)))  //for writing (including at least three non-zero digits)

*anti-log transformation
//	gen double temp_u_`gender' = temp_lnwage - temp_lnw_`gender' if e(sample)  //this line was moved forward when entering Excel of RMSE
sum temp_u_`gender'_group2

gen temp_wage_`gender'_group2 = exp(temp_lnw_`gender'_group2 + rnormal(0,r(sd)))  // to avoid retransformation bias

//R^2
predict temp_lnw2_`gender'_group2 if e(sample), ycon
corr temp_lnwage temp_lnw2_`gender'_group2 if e(sample)
putexcel A48=("R^2")  
putexcel B48=(r(rho)^2)  //R^2 of wage eqn
gen temp_R2_lnwage_`gender'_group2=r(rho)^2  //store this variable for writing to tex later

estadd scalar R2=temp_R2_lnwage_`gender'_group2

}

//esttab heckman_0 heckman_1 using heckman_01.csv, replace label cells(b(star fmt(a3)) t(par fmt(2)))  //for writing (including at least three non-zero digits)
esttab  heckman_1_group1 heckman_0_group1 using "$results_wi/heckman_10_group1.tex", replace label cells(b(star fmt(3))) stats(R2 N) nonumbers mtitles("Men" "Women") ///
collabels(none) ///
title(Determinants of hourly wages, men and women aged 16-75 (group 2: normal wages). Source: Our elaboration on PL EU-SILC input data for 2019 ///
\label{tab:wage-MF}) ///
addnote("*** Results significant at 0.1\%, ** 1\%, * 5\%.") //for writing tex including female and male(including at least three non-zero digits)

esttab  heckman_1_group2 heckman_0_group2 using "$results_wi/heckman_10_group2.csv", replace label cells(b(star fmt(3))) stats(R2 N) nonumbers mtitles("Men" "Women") ///
title(Determinants of hourly wages,  men and women aged 16-75 (group2: normal wages). Source: Our elaboration on PL EU-SILC input data for 2019 ///
\label{tab:wage-MF}) ///
collabels(none) ///
addnote("*** Results significant at 0.1\%, ** 1\%, * 5\%.") //for writing csv including female and male(including at least three non-zero digits)

//dummy of being included in the Heckman sample 
gen    temp_heckman_group2 =temp_heckman_0_group2 if dgn==0 & group2<. 
replace temp_heckman_group2=temp_heckman_1_group2 if dgn==1 & group2<.  

*check sensitivity of wage predictions 
sum temp_wage_0_group1 temp_wage_0_group2 if dgn==0 & temp_obs_wage>=800 & temp_obs_wage<900
sum temp_wage_0_group1 temp_wage_0_group2 if dgn==0 & temp_obs_wage>=900 & temp_obs_wage<1000

sum temp_wage_1_group1 temp_wage_1_group2 if dgn==1 & temp_obs_wage>=800 & temp_obs_wage<900
sum temp_wage_1_group1 temp_wage_1_group2 if dgn==1 & temp_obs_wage>=900 & temp_obs_wage<1000

*=======================================================================
*           Two ways of wage imputations
*=======================================================================

*------------------------------------------------------------
* // @@@ WAGE IMPUTATION METHOD #wage1 @@@
* make predicted wage=yivwg for everyone
*------------------------------------------------------------	
/*//make predicted wage=yivwg (yivwg: name for predicted hourly wage in UKMOD)
cap gen yivwg=temp_wage_0_group1 if dgn==0 & group1==1    //women with low wages 
replace yivwg=temp_wage_1_group1 if dgn==1 & group1==1    //men with low wages 
replace yivwg=temp_wage_0_group2 if dgn==0 & group2==1    //women with high wages  
replace yivwg=temp_wage_1_group2 if dgn==1 & group2==1    //men with high wages 
for non-working take group 2 prediction 
replace yivwg=temp_wage_0_group2 if dgn==0 & nonworking==1     
replace yivwg=temp_wage_1_group2 if dgn==1 & nonworking==1  
*/

/*Different Wage Structures: By splitting the workers into two wage groups, we are recognizing that the wage determination process might differ significantly between those reporting low wages and those earning higher wages. 
As a result, predicting wages for the non-employed needs to take both structures into account.
Reweighting Using Probabilities:
1/ When we compute the probability of being employed from each subsample, we capture the likelihood that a non-employed individual would "belong" to either group (low-wage or high-wage).
2/ Reweighting the predicted wages using these probabilities can be thought of as a weighted average of the potential wages from both models. 
This accounts for uncertainty about which wage group a non-employed individual might fall into if they were employed.
3/ Normalization: Dividing by the sum of the two probabilities ensures that the weights add up to 1, maintaining the coherence of the predicted wage distribution.
*/

*predicted wages for everyone incl working using predictions from equation 1
cap drop yivwg1
gen yivwg1 =. 
replace yivwg1 = temp_wage_0_group1 if dgn==0  
replace yivwg1 = temp_wage_1_group1 if dgn==1 
sum yivwg1

*predicted wages for everyone incl working using predictions from equation 2
cap drop yivwg2
gen yivwg2 =. 
replace yivwg2 = temp_wage_0_group2 if dgn==0  
replace yivwg2 = temp_wage_1_group2 if dgn==1 
sum yivwg2


*predicted wages for everyone incl working using mixed predictions 
foreach gender in 0 1 {
gen weight_`gender'_group1 = temp_pr_`gender'_group1 / (temp_pr_`gender'_group1 + temp_pr_`gender'_group2)
gen weight_`gender'_group2 = temp_pr_`gender'_group2 / (temp_pr_`gender'_group1 + temp_pr_`gender'_group2)
} 
cap drop yivwg
gen yivwg =. 
replace yivwg = weight_0_group1*temp_wage_0_group1 + weight_0_group2*temp_wage_0_group2 if dgn==0 //weight low * wage low + weight high * wage high 
replace yivwg = weight_1_group1*temp_wage_1_group1 + weight_1_group2*temp_wage_1_group2 if dgn==1 //weight low * wage low + weight high * wage high 

sum yivwg if group1==1
sum yivwg if group2==1
sum yivwg if nonworking==1

assert yivwg!=. 


*Trim predicted wage to get rid of outliers??? 
/*centile yivwg,  centile(1 2 3 4 5 95 96 97 98 99)  
return list
replace yivwg = `r(c_1)'  if yivwg <= `r(c_1)'
replace yivwg = `r(c_10)' if yivwg >= `r(c_10)'
*/
centile temp_obs_wage if lhw>0,  centile(1 2 3 4 5 95 96 97 98 99) 
return list
replace yivwg1 = `r(c_10)' if yivwg1 >= `r(c_10)'
replace yivwg2 = `r(c_10)' if yivwg2 >= `r(c_10)'
replace yivwg = `r(c_10)' if yivwg >= `r(c_10)'
sum yivwg1 if yivwg<. 
sum yivwg2 if yivwg<. 
sum yivwg if yivwg<. 


//gen temp_obs_wage=temp_y/(lhw*4.3)    
//observed wages vs predicted wages  
su temp_obs_wage yivwg if temp_work==1 & temp_heckman_group1==1 & yivwg!=-1
bysort dgn:su temp_obs_wage yivwg if temp_work==1 & temp_heckman_group1==1 & yivwg!=-1
//observed wages vs predicted wages  
su temp_obs_wage yivwg if temp_work==1 & temp_heckman_group2==1 & yivwg!=-1
bysort dgn:su temp_obs_wage yivwg if temp_work==1 & temp_heckman_group2==1 & yivwg!=-1


*********************************************
* Graph of predicted wage vs. observed wage *
*********************************************
version 14
**************
*scatterplot *
**************
*graph for both groups
foreach gender in 0 1 { //beginning of gender loop 

	twoway(scatter yivwg temp_obs_wage if dgn==`gender' & (temp_heckman_`gender'_group1 == 1 | temp_heckman_`gender'_group2==1) & yivwg>0)(line temp_obs_wage temp_obs_wage if dgn==`gender')
	graph export "$results_wi/wages_scatter_`gender'.png", as(png) replace
*graph for group 1
	twoway(scatter yivwg1 temp_obs_wage if dgn==`gender' & (temp_heckman_`gender'_group1 == 1) & yivwg1>0)(line temp_obs_wage temp_obs_wage if dgn==`gender')
	graph export "$results_wi/wages_scatter_`gender'_group1.png", as(png) replace
*graph for group 2
	twoway(scatter yivwg2 temp_obs_wage if dgn==`gender' & (temp_heckman_`gender'_group2 == 1) & yivwg2>0)(line temp_obs_wage temp_obs_wage if dgn==`gender')
	graph export "$results_wi/wages_scatter_`gender'_group2.png", as(png) replace

	
************	
*histogram *
************
*graph for both groups
if (`gender' == 0){
	
	twoway (histogram temp_obs_wage if dgn==`gender' & (temp_heckman_`gender'_group1 == 1 | temp_heckman_`gender'_group2==1) & temp_obs_wage != .,  ///
	       percent color(green) start(0) width(1)) ///
		   (histogram         yivwg if dgn==`gender' & (temp_heckman_`gender'_group1 == 1 | temp_heckman_`gender'_group2==1) & temp_obs_wage != ., ///
		   percent fcolor(none) lcolor(black) start(0) width(1)), ///
		   legend(order(1 "observed" 2 "predicted" )) ///
		   subtitle("Women") ///
		   ytitle("percent") ///
           xtitle("hourly wage, Euros") ///
           xscale(range(0 100))
}
else{
	
	twoway (histogram temp_obs_wage if dgn==`gender' & (temp_heckman_`gender'_group1 == 1 | temp_heckman_`gender'_group2==1) & temp_obs_wage != ., ///
	       percent color(green)  start(0) width(1)) ///
		   (histogram         yivwg if dgn==`gender' & (temp_heckman_`gender'_group1 == 1 | temp_heckman_`gender'_group2==1) & temp_obs_wage != ., ///
		   percent fcolor(none) lcolor(black) start(0) width(1)), ///
		   legend(order(1 "observed" 2 "predicted" )) ///
		   subtitle("Men") ///
		   ytitle("percent") ///
           xtitle("hourly wage, Euros") ///
           xscale(range(0 100))
}

graph export "$results_wi/obs_wage_`gender'.png", as(png) replace



*graph for group 1
if (`gender' == 0){
	
	twoway (histogram temp_obs_wage if dgn==`gender' & (temp_heckman_`gender'_group1 == 1) & temp_obs_wage != .,  ///
	       percent color(green)  start(0) width(1)) ///
		   (histogram        yivwg1 if dgn==`gender' & (temp_heckman_`gender'_group1 == 1) & temp_obs_wage != ., ///
		   percent fcolor(none) lcolor(black) start(0) width(1)), ///
		   legend(order(1 "observed" 2 "predicted" )) ///
		   subtitle("Women") ///
		   ytitle("percent") ///
           xtitle("hourly wage, Euros") ///
           xscale(range(0 100))
}
else{
	
	twoway (histogram temp_obs_wage if dgn==`gender' & (temp_heckman_`gender'_group1 == 1) & temp_obs_wage != ., ///
	       percent color(green)  start(0) width(1)) ///
		   (histogram        yivwg1 if dgn==`gender' & (temp_heckman_`gender'_group1 == 1) & temp_obs_wage != ., ///
		   percent fcolor(none) lcolor(black) start(0) width(1)), ///
		   legend(order(1 "observed" 2 "predicted" )) ///
		   subtitle("Men") ///
		   ytitle("percent") ///
           xtitle("hourly wage, Euros") ///
           xscale(range(0 100))
}

graph export "$results_wi/obs_wage_`gender'_group1.png", as(png) replace

*graph for group 2
if (`gender' == 0){
	
	twoway (histogram temp_obs_wage if dgn==`gender' & (temp_heckman_`gender'_group2==1) & temp_obs_wage != ., ///
	       percent color(green)  start(0) width(1)) ///
		   (histogram        yivwg2 if dgn==`gender' & (temp_heckman_`gender'_group2==1) & temp_obs_wage != ., ///
		   percent fcolor(none) lcolor(black) start(0) width(1)), ///
		   legend(order(1 "observed" 2 "predicted" )) ///
		   subtitle("Women") ///
		   ytitle("percent") ///
           xtitle("hourly wage, Euros") ///
           xscale(range(0 100))
}
else{
	
	twoway (histogram temp_obs_wage if dgn==`gender' & (temp_heckman_`gender'_group2==1) & temp_obs_wage != ., ///
	       percent color(green)  start(0) width(1)) ///
		   (histogram        yivwg2 if dgn==`gender' & (temp_heckman_`gender'_group2==1) & temp_obs_wage != ., ///
		   percent fcolor(none) lcolor(black) start(0) width(1)), ///
		   legend(order(1 "observed" 2 "predicted" )) ///
		   subtitle("Men") ///
		   ytitle("percent") ///
           xtitle("hourly wage, Euros") ///
           xscale(range(0 100))
}

graph export "$results_wi/obs_wage_`gender'_group2.png", as(png) replace
} //end of gender loop
 
duplicates report //50581  obs 

sum temp_obs_wage if temp_obs_wage>0, d
sum yivwg if yivwg>0, d

save afterheckman,replace

*--------------------------------------------------------------------------------------------------------------------------
*Drop individuals outside of flexible households (in "singles"' or couples' households)
*For the ease of running EUROMOD
*--------------------------------------------------------------------------------------------------------------------------
use afterheckman,clear
//already problematic with lhw_f vbl
duplicates report idperson  //count how many unique individuals there are
di r(unique_value) //42935  obs  

bysort idhh: egen temp_with_singles=total(temp_singles), missing  //missing as 0
replace temp_with_singles=(temp_with_singles>0)   //dummy of at least one family member is "singles"

bysort idhh: egen temp_with_couples=total(temp_couples), missing
replace temp_with_couples=(temp_with_couples>0)   //dummy of at least one family member is "couples"

count if temp_singles==1 & temp_n_ch>0 //885 obs 

//check whether a not flexible individual can have temp_with_couples=1 and temp_with_singles=1 at the same time 
su dag if temp_with_singles==1 &temp_with_couples==1 &temp_not_flexible==1  
tab les if temp_with_singles==1 &temp_with_couples==1 &temp_not_flexible==1  //they are either pre-school or student or pensioner or disabled 
***
su temp_singles temp_couples temp_not_flexible if temp_with_singles==1 &temp_with_couples==1  //this shows singles, couples, and not flexible individuals can all live together

count if temp_with_singles==1 &temp_with_couples==1  // 4,303 obs

//count if there are more than one flexible workers (lone parent+child aged between 16 and 18 and not student) in a "singles"' household
gen worker_count=(temp_not_flexible==0)
bysort idhh: egen number_workers_singleshh=total(worker_count) if temp_singles==1, missing
su number_workers_singles
count if number_workers_singleshh>1 & temp_singles==1   // 3,740 obs
duplicates report idhh if number_workers_singleshh>1 & temp_singles==1  

//check there are no more than TWO flexible workers in a "COUPLES"' household
bysort idhh: egen number_workers_coupleshh=total(worker_count) if temp_couples==1, missing
su number_workers_couples
count if number_workers_coupleshh>2 & temp_couples==1 //
drop if number_workers_coupleshh>2 & temp_couples==1 //(92 observations deleted)
duplicates report idperson  //count how many unique individuals there are
di r(unique_value) // 42843 obs 

count if number_workers_coupleshh<2 & temp_couples==1   //no such obs 
drop if number_workers_coupleshh<2 & temp_couples==1 
duplicates report idperson  //count how many unique individuals there are
di r(unique_value)  //42843 obs

//assert number_workers_coupleshh==2 if temp_couples==1
assert number_workers_coupleshh>=2 if temp_couples==1

//dropping mixed hholds with singles and couples 
count if temp_with_singles==1 &temp_with_couples==1 //  4,267obs
drop if temp_with_singles==1 &temp_with_couples==1  //to remove "mixed hhs" (hhs who are flexible singles but live with flexible couples,
// or hhs who are flexible couples but live with flexible singles)
duplicates report idperson  //count how many unique individuals there are
di r(unique_value) //41,333 obs 

*No. of hhs (lone parent+child aged between 16 and 18 and not student) 
drop if number_workers_singleshh>1 & temp_singles==1   //to remove hhs with multiple ls flexible singles living together
//(3,181 observations deleted)
duplicates report idperson  //count how many unique individuals there are
di r(unique_value) //35395 obs 

assert number_workers_singles==1 if temp_singles==1

gen temp_alt_n=(temp_with_singles==1 & temp_with_couples==0) //dummy of individuals that should have n alternatives
gen temp_alt_nsq=(temp_with_couples==1)   //dummy of individuals that should have n^2 alternatives
gen temp_drop=(temp_with_singles==0 & temp_with_couples==0)  //dummy of individuals that can be dropped from EUROMOD input data 
//because they are neither singles nor couples and do not live with singles or couples
assert temp_not_flexible==1 if temp_drop==1  //check that all individuals who will be dropped are not flexible
assert temp_alt_n+temp_alt_nsq+temp_drop==1

//check hours of work after all the drops 
fre temp_lhw_dobs_0 if dgn==0 & temp_couples ==1 //24.3% with zero hours ==> 23.93%
fre temp_lhw_dobs_1 if dgn==1 & temp_couples ==1 //8.6% with zero hours ==> 2.73% 

fre temp_lhw_dobs_0 if dgn==0 & temp_singles_indep==1 //33.9% with zero hours ==> 12.44% 
fre temp_lhw_dobs_1 if dgn==1 & temp_singles_indep==1 //24.3% with zero hours ==> 6.20% 

fre temp_lhw_dobs_0 if dgn==0 & temp_singles_dep==1 //48.2% with zero hours ==>64.69%
fre temp_lhw_dobs_1 if dgn==1 & temp_singles_dep==1 //26.5% with zero hours ==>6.98%


*=======================================================================
*           Labour supply alternatives
*=======================================================================
tab les if temp_drop==1
tab dag if temp_drop==1 &(les==2|les==3)

drop if temp_drop==1  //to reduce the burden of EUROMOD
duplicates report idperson  //count how many unique individuals there are
//(9,457 observations deleted)  25938  obs remain 

* create columns with imputed alternatives (same for everyone who is labour supply flexible)
foreach gender in 0 1{
local i = 0
levelsof temp_lhw_dobs_`gender', local(levels)
foreach l in `r(levels)' {
	gen byte temp_lhw_dobs_`gender'_`i' =  `l' if temp_not_flexible==0
	local i = `i' + 1
}  //loop end of ls alternatives `i'
}  //loop end of gender `gender'
sum temp_lhw_dobs_*


/*
forvalues i = 1 (1) $n_workchoices{
	assert lhw != .
	replace temp_bracket = `i' if lhw > $min_hours_`i'
}
*/

* choice set: generation of $n_choices^2 columns
// first index refers to male choice, second index refers to female choice
// note: couples (both partners flexible) have access to all $n_choices^2 options, 
// note: Although "singles" have access only to $n_choices options, I replicate these $n_choices across all choices of their partners.
// note: not flexible individuals' all options =0 hrs 
// Due to the way to construct fake id* to cheat EUROMOD, the treatment to "singles" and not flexible individuals is only for the purpose 
// of linking with flexible people in the same hh to provide info for EUROMOD.
forvalues m=0/$n_workchoices  {
	forvalues f=0/$n_workchoices  {
	
		capture drop lhw_`m'`f'
		gen byte lhw_`m'`f' = .
		replace lhw_`m'`f'=0 if temp_not_flexible==1  //both genders of not flexible individuals
		// males
		replace lhw_`m'`f' = temp_lhw_dobs_1_`m' if dgn == 1 & (temp_couples==1 |temp_singles==1) 		 //male partner in flexible couples	and male individuals in "singles"	 
		
		// females
		replace lhw_`m'`f' = temp_lhw_dobs_0_`f' if dgn == 0 & (temp_couples==1 |temp_singles==1)  		 //female partner in flexible couples and female individuals in "singles" 	 
	}
}

* choice conversion
// for flexible couples, flag for choice_`m'`f' is switched on only when the male partner chooses `m' and the female partner chooses `f'
// for second type of "singles", the inflexible partner always chooses 1st bracket (ie. 0 hours)
// for first type of "singles" (without a partner), we assume that their virtual partner chooses 1st bracket (ie. 0 hours).
// first index refers to male choice, second index refers to female choice

add_partner_variables "temp_bracket_0 temp_bracket_1 dgn" 
		replace partner_temp_bracket_0 = 0 if idpartner>0 &partner_dgn==0 &(temp_p_student==1|temp_p_sick_dis==1|temp_p_workage==0) //second type of "singles"' partner must not work
		replace partner_temp_bracket_1 = 0 if idpartner>0 &partner_dgn==1 &(temp_p_student==1|temp_p_sick_dis==1|temp_p_workage==0) //second type of "singles"' partner must not work


forvalues m=0/$n_workchoices {
	forvalues f=0/$n_workchoices {
		gen byte temp_choicehh_`m'`f' = .
		// males
		replace temp_choicehh_`m'`f' = (temp_bracket_1 == `m' & partner_temp_bracket_0 == `f') 	if dgn == 1 & temp_couples==1  	 //male partner in flexible couples
		replace temp_choicehh_`m'`f' = (temp_bracket_1 == `m') 							if dgn == 1 & temp_singles==1 & `f' == 0   	//male "singles"
		// females
		replace temp_choicehh_`m'`f' = (temp_bracket_0 == `f' & partner_temp_bracket_1 == `m') 	if dgn == 0 & temp_couples==1  	 //female partner in flexible couples
		replace temp_choicehh_`m'`f' = (temp_bracket_0 == `f') 							if dgn == 0 & temp_singles==1 & `m' == 0   	//female "singles"
	}
}


drop partner_temp_bracket* 
*------------------------------------------------------------
* Earnings
*------------------------------------------------------------	
//cap drop yem yse 
replace yem = yem + yemtj + yemxp + yemaj + yempv
replace yse = yse + yseib + yseil
replace yem=0 if yem<0
replace yse=0 if yse<0

gen temp_em=(yem>yse |(yem==yse & yem!=0))  //assign income to be employed income or self-employed income depending on whether yem>=yse for workers
gen temp_se=(yse>yem)   //assign income to be employed income or self-employed income depending on whether yem>yse for workers

assert temp_em==(1-temp_se) if yem!=0|yse!=0 //checking that non-zero hours working regimes either belong to temp_em or temp_se category
gen temp_nonworker=(yem==0 & yse==0)
assert (temp_em+temp_se+temp_nonworker==1) //checking that all regimes belong to one of the following: temp_em, temp_se, temp_nonworker
//for workers' all states, assume all income are employed income or self-employed income depending which is their major income source in their actual state

forvalues m=0/$n_workchoices {
	forvalues f=0/$n_workchoices {
gen yem_`m'`f' = .
gen yse_`m'`f' = .

replace yem_`m'`f'=yivwg*lhw_`m'`f'*4.3 if temp_em==1		   
replace yse_`m'`f'=0 if temp_em==1 

replace yse_`m'`f'=yivwg*lhw_`m'`f'*4.3 if temp_se==1  
replace yem_`m'`f'=0 if temp_se==1 

// for non-workers' counterfacual states, assume all income are employed income
replace yem_`m'`f'=yivwg*lhw_`m'`f'*4.3 if temp_nonworker==1	
replace yse_`m'`f'=0 if temp_nonworker==1	

  }
}

gen temp_yem=yem
gen temp_yse=yse
drop yem yse
*NOTE: for both the actual and counter-factural states, yem and yse are computed using wage*discretised hours of work. This now holds automatically because wage is generated as income/discritized hours


*-----------------------------------------------------------------------------------
* Generation of new identifiers for each LS alternative
*-----------------------------------------------------------------------------------
/*
foreach var in idhh idperson idpartner idfather idmother {
	capture drop `var'*
}
*/
forvalues m=0/$n_workchoices {
	forvalues f=0/$n_workchoices {
		foreach var in idhh idperson idpartner idfather idmother  {
			gen double `var'_`m'`f' = `var' * 100 + `m'*10 + `f'  //fake id to cheat EUROMOD
			replace `var'_`m'`f' = 0 if `var' == 0
		}
	}
}

*check idperson identifies persons uniquely
duplicates r idperson
gen double temp_idorigperson2=idperson		 			//save original id. idorigperson (within hh id) already existed and not the same as idperson
gen temp_idorigpartner=idpartner
gen temp_idorighh=idhh
gen temp_idorigmother=idmother
gen temp_idorigfather=idfather
drop idperson idpartner idhh idmother idfather

format temp_id* %15.0g 
duplicates r temp_idorigperson2
di r(unique_value) //8045 obs
/*
foreach var of varlist idhh idperson idpartner idfather idmother lhw yem yse {
	quietly rename `var' obs_`var'
}

*/
preserve
drop idhh_* idperson_* idpartner_* idfather_* idmother_*  lhw_* yem_* yse_* temp_choicehh_*
save full_info,replace
restore
save beforeReshape.dta,replace


*=======================================================================
*            Reshaping data 
*=======================================================================

use beforeReshape.dta, clear
duplicates report temp_idorigperson2  //count how many unique individuals there are
di r(unique_value) //29540  obs

keep  temp_idorigperson2 idhh_* idperson_* idpartner_* idfather_* idmother_*  lhw_* yem_* yse_* temp_choicehh_*

local reshapevbles = "idhh_ idperson_ idpartner_ idfather_ idmother_  lhw_ yem_ yse_  temp_choicehh_"
reshape long `reshapevbles', i(temp_idorigperson2) j(temp_option) string


format id* %15.0g 
		foreach var in idhh idperson idpartner idfather idmother  lhw yem yse  temp_choicehh  {
		rename `var'_ `var'
}
duplicates report idperson	// no duplicates
duplicates report idhh		

merge m:1 temp_idorigperson2 using full_info
assert _merge==3
drop _merge
gen ind_option = substr(temp_option,1,1) if dgn==1  //alternative bracket for individual male
replace ind_option = substr(temp_option,2,1) if dgn==0 //alternative bracket for individual female
destring ind_option, force replace
gen temp_choice=(ind_option==temp_bracket_0) if dgn==0  //dummy for female individual choice
replace temp_choice=(ind_option==temp_bracket_1) if dgn==1  //dummy for male individual choice

drop ind_option

destring temp_option, force gen (temp_seq)
//check data structure 
gsort temp_idorigperson2 temp_seq //Place observations in ascending order of temp_seq within ascending order of original person id
bysort temp_idorigperson2:egen temp_seq2=seq() //give each working regime a label from 1 to $n_choice^2
replace lhw=0 if temp_not_flexible==1  //not flexible persons should have zero hours of work

bysort temp_idorigperson2: egen double mean_choicehh=mean(temp_choicehh)  //compute the mean of flag of hh choice for the same individual
assert mean_choicehh==1/($n_choices)^2 if temp_couples==1 //for an individual in a flexible couple, 1 option is chosen from ($n_choices)^2 options
assert mean_choicehh==1/($n_choices) if temp_singles==1  //for an individual in "singles", 1 option is chosen from $n_choices options
assert lhw!=. & yem!=. & yse!=. if temp_singles==1|temp_couples==1 //make sure lhw, yse, yse are not missing for sample to be included in labour supply estimation
drop mean_choicehh

assert temp_choicehh!=. if temp_couples==1  
assert temp_choicehh==. if temp_not_flexible==1
//note: for each individual in "singles", $n_choices out of $n_choices^2 temp_choicehh are non-missing

gen count=1 
bysort temp_idorigperson2: egen sum_option=total(count)  //compute the sum of options
assert sum_option==$n_choices^2   //up to this point, every individual has $n_choices^2 alternatives
drop count sum_option


//update in v8
drop if temp_choicehh==. & temp_singles==1   //drop invalid rows for singles
duplicates report temp_idorigperson2  //count how many unique individuals there are
di r(unique_value)


bysort idhh: egen temp_with_singles2=total(temp_singles)  //the previously generated temp_with_singles may not be useful because up to this point some singles are dropped already 
drop if temp_with_singles2==0 & temp_with_couples==0 & temp_not_flexible==1  //delete not flexible people with no singles or couples to attach to
duplicates report temp_idorigperson2  //count how many unique individuals there are
di r(unique_value) //28235 obs 

gen count=1
bysort temp_idorigperson2: egen sum_option=total(count)  //compute the sum of options

assert sum_option==$n_choices^2 if temp_alt_nsq==1  //yes
assert sum_option==$n_choices if temp_alt_n==1  
su temp_alt_nsq temp_with_singles temp_with_couples if temp_not_flexible==1
drop count sum_option
//check again
assert temp_choicehh!=. if temp_couples==1
assert temp_choicehh!=. if temp_singles==1  //this is new because now singles only have $n_choices kept, solved-contradiction: all aged 16,17,temp_alt_nsq==1, having 12 choices
assert temp_choicehh==. if temp_not_flexible==1

*+++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
* Correct values for benefits 1/2
*+++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
// @@@ BENEFITS COUNTERFACTUAL ALLOCATION: ASSUMPTION #2(A) @@@
/*SIMULATED BENEFITS:
Do not worry about them as EUROMOD calculates
the right amount in all choices, given other variables are set correctly.

*UK: Notes about bunct_s (unemployment benefit (JSA)): PARTLY SIMULATED, i.e. IT IS SIMULATED BUT THE SIMULATION TAKES SOME VALUES FROM THE DATA. YOU CAN CONSIDER THAT AS "SIMULATED"
//check which variables are used to simulate and manipulate those variables rather than the bunct_s per se, to make bunct_s=0:
preserve
keep id* les bunct
rename les temp_les
rename bunct temp_bunct
save les_bunct,replace //store the original les and bunct for future use if needed
restore
replace les=5 if temp_singles==1|temp_couples==1
replace bunct=0 if temp_singles==1|temp_couples==1
*/

// @@@ BENEFITS COUNTERFACTUAL ALLOCATION: ASSUMPTION #2(B1) @@@
/*BENEFITS NOT SIMULATED, COMPATIBLE WITH A WORKING CONDITION BUT DEPEND ON YEM\LHW:
Set them to zero (Otherwise they are positive only in the observed choice and not modelled in the other choices, 
and this creates a bias in the estimates of the utility function).*/
*Italy 
drop if (bmals>0|bmase>0)& lhw==0 & (temp_singles==1|temp_couples==1) // bmals:Maternity payments (lump sum); bmase:Maternity payments (only self emp).
duplicates report temp_idorigperson2  //count how many unique individuals there are
di r(unique_value)

replace bsa00=0 if temp_singles==1|temp_couples==1   //Social assistance(Minimum Insertion Income )
//replace bsa01=0 if temp_singles==1|temp_couples==1   //Social assistance (Basic Needs Debit Card ) : no longer available in 2018

/*UK
replace bot=0 if temp_singles==1|temp_couples==1   //other benefits
drop if (bmaer>0|bmana>0)& lhw==0 & (temp_singles==1|temp_couples==1) // bmaer: Statutory maternity pay; bmana: Maternity Allowance (Only 40 obs are dropped from the original whole sample)
*Notes about maternity leave:
// Assume that one who receives at least one of the these benefits (Statutory maternity pay (bmaer) or Maternity Allowance (bmana)) 
//as being on maternity leave but think of them as “working”.
*/

/*HU: No such benefits (maternity ones are simulated)*/

/*PL: 
fre bcc	//Supplement to the family allowance for parents who take unpaid childcare leave to care for a young child.
fre bchunlp //benefit for unemployed lone parents
fre bma	//Maternity allowance
fre ysv	//severance payment
foreach var in bcc bchunlp bma ysv {
replace `var'=0 if temp_singles==1|temp_couples==1   
} 
/*(488 real changes made)
(0 real changes made)
(4,236 real changes made)
(20 real changes made)
*/

// @@@ BENEFITS COUNTERFACTUAL ALLOCATION: ASSUMPTION #2(B2) @@@
/*BENEFITS NOT SIMULATED, NOT COMPATIBLE WITH A WORKING CONDITION AND DO NOT DEPEND ON YEM\LHW:
Set them equal to the amount in the observed choice.*/
*/
*Italy
/*
bchot: Child benefit (Assegno per famiglia con almeno 3 figli minori)
bed: Scholarships and grants
bho: Housing benefits 
*/
foreach var in bchot bed bho { 
//cap drop mean_`var'
bysort temp_idorigperson2: egen mean_`var'=mean(`var')
gen diff_`var'=`var'-mean_`var' 
assert diff_`var'<0.1  //make sure `var' is equal to the amount in the observed choice
drop diff_`var'
}

/* HU: 
bed: education related income (oktatással kapcsolatos támogatás)
bho: housing benefit
botre: other regular benefits - N/A in the dataset 
bfaot: other family benefits (includes maternity allowance, child care fee and nursing fee) - N/A in the dataset 
*/

/*PL: 
fre bsaot //neither permanent nor temporary social assistance ==> granted once or occasionally for specific urgent needs
fre bed	//scholarships

cap drop mean_*
foreach var in bed bsaot { 
bysort temp_idorigperson2: egen mean_`var'=mean(`var')
//assert `var'==mean_`var'  //make sure `var' is equal to the amount in the observed choice
assert abs(`var' - mean_`var') <= 0.1 
drop mean_`var'
}
*/

// @@@ BENEFITS COUNTERFACTUAL ALLOCATION: ASSUMPTION #2(B3) @@@
/*
BENEFITS NOT SIMULATED, NOT COMPATIBLE WITH A WORKING CONDITION AND AN INDIVIDUAL RECEIVES THEM IN THE OBSERVED CHOICE (E.G. A DISABILITY BENEFIT):
Exclude this individual from the sample used for labour supply estimates because it means that, in the observed choice, the individual
has some charateristics incompatible with a working condition
*/
* Italy 
drop if bunct01>0 & (temp_singles==1|temp_couples==1)  //Unemployment benefit (Cassa Integrazione Guadagni)
drop if bunct02>0 & (temp_singles==1|temp_couples==1)  //Unemployment benefit (Indennita' di Disoccupazione - Mobilita')
drop if bunst>0 & (temp_singles==1|temp_couples==1)  //Unemployment benefit s.t. training
drop if yunsv>0 & (temp_singles==1|temp_couples==1)  //Severance pay (Liquidazioni da lavoro - TFR)
duplicates report temp_idorigperson2  //count how many unique individuals there are
di r(unique_value) // 22259

/*UK
drop if bedes>0 & (temp_singles==1|temp_couples==1) //Student payments
drop if bedsl>0 & (temp_singles==1|temp_couples==1) //Student Loan
drop if bdioa>0 & (temp_singles==1|temp_couples==1) //Attendance allowance
drop if bdisc>0 & (temp_singles==1|temp_couples==1) //Disability living allowance
drop if bdimb>0 & (temp_singles==1|temp_couples==1) //Disability living (mobility) allowance
drop if bdiscwa>0 & (temp_singles==1|temp_couples==1) //PIP living allowance
drop if bdimbwa>0 & (temp_singles==1|temp_couples==1) // PIP mobility

drop if bdict0117>0 & (temp_singles==1|temp_couples==1) //Incapacity Benefit 2017
drop if bdict0118>0 & (temp_singles==1|temp_couples==1) //Incapacity Benefit 2018
drop if bdict0217>0  & (temp_singles==1|temp_couples==1) //Contributory ESA 2017
drop if bdict0218>0  & (temp_singles==1|temp_couples==1) //Contributory ESA 2018

drop if bdiwi>0 & (temp_singles==1|temp_couples==1) //Industrial injuries pension
drop if bcrdi>0 & (temp_singles==1|temp_couples==1) //Invalid care allowance
drop if bdisv>0 & (temp_singles==1|temp_couples==1) //Severe disablement allowance
drop if bhlwk>0 & (temp_singles==1|temp_couples==1)  //Statutory sick pay
drop if buntr>0 & (temp_singles==1|temp_couples==1) //Training allowance
*/

/*HU: only pdi - disability pension -  could be classified as such  
drop if pdi>0 & (temp_singles==1|temp_couples==1) */

/*PL: all pensions are compatible with working condition but their earnings are (strictly) limited and may affect their pension. Not sure how to account for that because they are not simulated.  
==> opted for removing people on disability pensions completely 
fre pdi00 //Disability pension (agricultural and non-agricultural)
fre pdinw //Social pension
fre poa00 //Retirement pension (agricultural and non-agricultural)
fre poafr //Farmer's structural pension
fre poaot //pension : old age : other
fre psu00 //Survivors pension (agricultural and non-agricultural)
fre pyr	//Pre-retirement allowance and benefit

drop if pdi00>0 | pdinw>0 & (temp_singles==1|temp_couples==1) //(5,896 observations deleted)
*/
/////////////////////////////////////////////////////////////
//Now after benefit correction, check data structure again //
/////////////////////////////////////////////////////////////
gen d=1
bysort temp_idorigperson2: egen count=total(d)
su count
drop if count!=($n_choices)^2 &temp_alt_nsq==1
duplicates report temp_idorigperson2  //count how many unique individuals there are
di r(unique_value) 

drop if count!=($n_choices) &temp_alt_n==1
duplicates report temp_idorigperson2  //count how many unique individuals there are
di r(unique_value) 

drop d count
gsort temp_idorigperson2 temp_seq //Place observations in ascending order of temp_seq within ascending order of original person id
assert lhw==0 if temp_not_flexible==1  //not flexible persons should have zero hours of work

bysort temp_idorigperson2: egen double mean_choicehh=mean(temp_choicehh)  //compute the mean of flag of hh choice for the same individual
assert mean_choicehh==1/($n_choices)^2 if temp_couples==1 //for an individual in a flexible couple, 1 option is chosen from ($n_choices)^2 options
assert mean_choicehh==1/($n_choices) if temp_singles==1  //for an individual in "singles", 1 option is chosen from $n_choices options
assert lhw!=. & yem!=. & yse!=. if temp_singles==1|temp_couples==1 //make sure lhw, yse, yse are not missing for sample to be included in labour supply estimation

drop mean_choicehh

//@@@ tax compliance assumption #1@@@
* Italy 
//assume full tax compliance, set yseev and ysenr to 0 and hence set TCA  off in EUROMOD
//NOTE: an additional step to finish this assumption is to set TCA off which means adding -extSwitch "TCA=off" in the command to run EUROMOD later
//      Without this additional step, EUROMOD will still keep the defualt setting, i.e. TCA is on. 
//replace yseev=0 
//replace ysenr=0

//@@@ tax compliance assumption #2@@@
//assume no full tax compliance, fill in yseev, ysenr
//replace yseev=0.5*yse  //50% SE income reported to tax authority under no full tax compliance
//replace ysenr=0.5*yse  //50% SE income not reported to tax authority under no full tax compliance
gen ratio_yseev=yseev/(yseev+ysenr)   //this is how the ratio of total se income reported to tax authority (assume this to be the same in every alternative for the same individual)
gen ratio_ysenr=ysenr/(yseev+ysenr)   //this is how the ratio of total se income not reported to tax authority (assume this to be the same in every alternative for the same individual)
replace yseev=ratio_yseev*yse if yseev!=0|ysenr!=0
replace ysenr=ratio_ysenr*yse if yseev!=0|ysenr!=0
assert yseev!=.
assert ysenr!=.


*------------------------------------------------------------
* Store information not for EUROMOD for later use
*------------------------------------------------------------	
preserve
keep id* temp*
save temp_file.dta, replace
restore
duplicates report temp_idorigperson2  //count how many unique individuals there are
di r(unique_value) //22222
assert temp_singles_indep+temp_singles_dep+temp_couples+temp_not_flexible==1
count if temp_singles_indep==1&temp_choicehh==1 //4,850
count if temp_singles_dep==1 &temp_choicehh==1 //1,237
count if temp_couples==1 &temp_choicehh==1 //6,913
count if temp_not_flexible==1&temp_choicehh==1 //0

/*
VERY IMPORTANT: 
PL model does not use yem and yse as other models do. PL splits these income by type because different tax regimes are applied to different types of earnings  
This needs to be chnaged before data enters the model otherwise there will be no diferences in earnings by alternatives 
/////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
foreach var in yempj yemtj yseag ysebs {
gen temp_`var'= `var'
} //save original values 

cap drop yempj yemtj
gen yempj = 0
replace yempj = yem if temp_yempj>0 & temp_yemtj==0
gen yemtj = 0
replace yemtj = yem if temp_yempj==0 & temp_yemtj>0

cap drop yseag ysebs 
gen yseag = 0
replace yseag = yse if temp_yseag>0 & temp_ysebs==0
gen ysebs = 0
replace ysebs = yse if temp_yseag==0 & temp_ysebs>0 
*end of correction 
////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
*/

save individuals.dta,replace

*=======================================================================
*           create EUROMOD input data
*=======================================================================
*----------------------------------------------------------------------------------------------------
* singles_wage1.dta as input data(Predicted wage for everyone), but not in the EM input folder yet
*-----------------------------------------------------------------------------------------------------	
use individuals,clear
drop temp*                                                 //This is because as per EUROMOD conventions, some variables should not appear in the input database.
sort idhh idperson
drop number*  partner_dgn _est* //ratio*

save individuals_wage1.dta, replace

*-------------------------------------------------------------------------------------------------------------
* singles_wage2.dta as input data(Predicted wage for non-workers only), but not in the EM input folder yet
*-------------------------------------------------------------------------------------------------------------	
use individuals,clear
drop number*  partner_dgn _est* //ratio*

***************************************************
* // @@@ WAGE IMPUTATION METHOD #wage2@@@
* make predicted wage=yivwg only for non-workers 
*(before this yivwg=predicted wage for everyone)
****************************************************	
replace yivwg=temp_obs_wage if temp_em==1|temp_se==1 //for workers used for the Heckman estimation, wages=actual wages

//for workers' all states, assume all income are employed income or self-employed income depending which is their major income source in their actual state
replace yem=yivwg*lhw*4.3 if temp_em==1		   
replace yse=0 if temp_em==1 

replace yse=yivwg*lhw*4.3 if temp_se==1                     
replace yem=0 if temp_se==1 

// for non-workers' counterfacual states, assume all income are employed income
replace yem=yivwg*lhw*4.3 if temp_nonworker==1	&temp_choice==0  


/*VERY IMPORTANT: here's an additional correction of earnings specific for PL model 
/////////////////////////////////////////////////////////////////////////////////////////////////////////////////
//for workers' all states, assume all income are employed income or self-employed income depending which is their major income source in their actual state
replace yempj=yivwg*lhw*4.3 if temp_em==1 &  yempj>0
replace yemtj=yivwg*lhw*4.3 if temp_em==1 &  yemtj>0
replace yseag=0 if temp_em==1 
replace ysebs=0 if temp_em==1 

replace yseag=yivwg*lhw*4.3 if temp_se==1 & yseag>0                 
replace ysebs=yivwg*lhw*4.3 if temp_se==1 & ysebs>0  
replace yempj=0 if temp_se==1 
replace yemtj=0 if temp_se==1 

// for non-workers' counterfacual states, assume all income are employed income
replace yempj=yivwg*lhw*4.3 if temp_nonworker==1	&temp_choice==0 
replace yemtj=yivwg*lhw*4.3 if temp_nonworker==1	&temp_choice==0  
*end of correction 
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////
*/

drop temp*                                                 //This is because as per EUROMOD conventions, some variables should not appear in the input database.
sort idhh idperson

save individuals_wage2.dta, replace

*+++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
* Correct values for benefits 2/2
*To be precise, no actual correction is done here, the point is to replicate benefits to 
*all alternatives to make a data set called special_partners.dta,
*and append this to the "singles" to make EUROMOD input data
// @@@ BENEFITS COUNTERFACTUAL ALLOCATION: ASSUMPTION #1 @@@
*+++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++

*loop through wage1, wage2:export as em input file, then run EM, then save output in the result folder for labour supply estimation, 
*named "individuals_output_wage`i'"

foreach i in 1 2{ 
//local i=2  //only do for wage1 
use individuals_wage`i',clear
export delimited "$em_input\$file_input.txt", replace nolabel delim(tab) //create input data for EUROMOD
************************************************************
*						Run EUROMOD with Stata
************************************************************
//note that input data for PL is in national currency - but we want output is euros - this needs to be manually changed in model settings. 
version 13
* Call EUROMOD 

capture erase "${em_output}\$file_output.txt"  //erase previous output file, this is done in case EUROMOD call from Stata fails, to be sure we are not opening an early run of the model
 //2018 earnings (2019 data) and 2018 system                                                          
shell "${em_exe}" -emPath "${em_models}" -sys IT_2018 -data IT_2019_a1 -forceOutputInEuro //call EUROMOD 1:Program to call 2: path for folder 3: system name 4: dataset to use

*import EUROMOD RUN

import delimited "${em_output}\$file_output.txt", clear  //import data from txt file in output folder 

save individuals_output_wage`i',replace

}

log close
