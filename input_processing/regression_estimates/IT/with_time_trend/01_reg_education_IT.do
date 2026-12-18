/*******************************************************************************
* PROJECT:  		SimPaths EU 
* SECTION:			Education
* OBJECT: 			Final Probit Models 
* AUTHORS:			Daria Popova, Justin van de Ven, Ashley Burdett, 
*					Aleksandra Kolndrekaj 
* LAST UPDATE:		October 2026 AK
* COUNTRY: 			Italy 
********************************************************************************
* NOTES: 			
*******************************************************************************/

clear all
set more off
set mem 200m
set type double
set maxvar 30000

* Set off log 
cap log close 
log using "$dir_log/reg_education.log", replace


/********************************* SET EXCEL FILE *****************************/

* Info sheet
putexcel set "$dir_work/reg_education", sheet("Info") replace
putexcel A1 = "Description:", bold
putexcel B1 = "Model parameters governing projection of education status"

putexcel A2 = "Authors:", bold
putexcel B2 = "Ashley Burdett, Aleksandra Kolndrekaj" 	
putexcel A3 = "Last edit:", bold
putexcel B3 = "22 Oct. 2026 AK"

putexcel A5 = "Process:", bold
putexcel B5 = "Description:", bold
putexcel A6 = "E1a"
putexcel B6 = "Probit regression estimates of exiting education"
putexcel A7 = "E1b"
putexcel B7 = "Probit regression estimates of returning to education"
putexcel A8 = "E2"
putexcel B8 = "Generalized ordered logit regression estimates of education attainment - individuals aged 16+ exiting education in t."
putexcel A9 = "E2a_raw"
putexcel B9 = "Raw generalized ordered logit regression estimates of education attainment - individuals aged 16+ exiting education. Useful for the 'Gologit predictor' file."

putexcel A11 = "Notes:", bold
putexcel B11 = "Regions: IT1 =  Northwest , IT2 = South , IT3 = Islands , IT4 =  Northeast , IT5 = Central."


putexcel set "$dir_work/reg_education", sheet("Gof") modify
putexcel A1 = "Goodness of fit", bold		


/********************************* PREPARE DATA *******************************/

* Load data 
use "$dir_input_data/${country}_pooled_ipop.dta", clear

* Ensure missing is missing 
recode ded dgn dag der dagsq drgn1 stm deh_c3 deh_c4 les_c3 ydses_c5 (-9 = .) 

* Set data 
xtset idperson swv
sort idperson swv 

* Remove children 
drop if dag < 15


* Adjust variables 

* Create student flag 
cap gen Dst = .
replace Dst = 0 if les_c3 !=2 
replace Dst = 1 if les_c3 == 2 
replace Dst = . if les_c3 == . 

* Centering age 
gen Dag16=1 if dag==16
replace Dag16=0 if dag!=16

* Time transformations
* Year centered around 2000 (- helps to avoid invertability issue)
replace stm = stm - 2000
fre stm 

* Year dummies
gen y2011 = (stm == 11)
gen y2012 = (stm == 12)
gen y2013 = (stm == 13)
gen y2014 = (stm == 14)
gen y2015 = (stm == 15)
gen y2016 = (stm == 16)
gen y2017 = (stm == 17)
gen y2018 = (stm == 18)
gen y2019 = (stm == 19)
gen y2020 = (stm == 20)
gen y2021 = (stm == 21)
gen y2022 = (stm == 22)
gen y2023 = (stm == 23)
gen y2024 = (stm == 24)

* Post COVID
gen Post2020 = (stm > 20)



* Recode educational attianment ascending 
recode deh_c3 (1 = 3) (3 = 1), gen(deh_c3_recoded)	

* Labelling and formatting variables
label def jbf 1 "Employed" 2 "Student" 3 "Not Employed"			
label def gdr 1  "Male" 0 "Female"
label def yn	1 "Yes" 0 "No"
label def hht 1 "Couples with No Children" 2 "Couples with Children" ///
				3 "Single with No Children" 4 "Single with Children" 		
lab def deh_c3_recoded 1 "Low" 2 "Medium" 3 "High"

label val dgn gdr
label val les_c3 jbf 
label val ded yn
label val dhhtp_c4 hht
label val deh_c3_recoded deh_c3_recoded
				
label var dgn "Gender"
label var dag "Age"
label var dagsq "Age Squared"
label var drgn1 "Region"
label var stm "Year"
label var les_c3 "Employment Status: 3 Category" 
label var deh_c3 "Educational Attainment: 3 Category"
label var deh_c4 "Educational Attainment: 4 Category"
label var dhhtp_c4 "Household Type: 4 Category"
label var dnc "Number of Children in Household"
label var dnc02 "Number of Children aged 0-2 in Household"

* Alter names and create dummies for automatic labelling 
gen Dgn = dgn 
gen demMaleFlag = dgn


gen Dag = dag  
gen Dag_sq = dagsq 

gen demAge = dag
gen demAgeSq = dagsq



tab drgn1, gen(${country}) 
global regions "i.IT1 i.IT2 i.IT3 i.IT4 i.IT5"

gen demRgn = drgn1
tab drgn1, gen(demRgn_)

rename demRgn_1  demRgnIT3
rename demRgn_2  demRgnIT6
rename demRgn_3  demRgnIT7
rename demRgn_4  demRgnIT8
rename demRgn_5  demRgnIT9


tab deh_c3, gen(Deh_c3_)
rename Deh_c3_1 Deh_c3_High
rename Deh_c3_3 Deh_c3_Low

gen eduHighestC3 = deh_c3
gen eduHighestC3L1 = L1.deh_c3

gen eduHighestC3High   = (deh_c3 == 1) if !missing(deh_c3)
gen eduHighestC3Medium = (deh_c3 == 2) if !missing(deh_c3)
gen eduHighestC3Low    = (deh_c3 == 3) if !missing(deh_c3)

gen eduHighestC3HighL1   = (L1.deh_c3 == 1) if !missing(L1.deh_c3)
gen eduHighestC3MediumL1 = (L1.deh_c3 == 2) if !missing(L1.deh_c3)
gen eduHighestC3LowL1    = (L1.deh_c3 == 3) if !missing(L1.deh_c3)



tab deh_c4, gen(Deh_c4_)
rename Deh_c4_1 Deh_c4_Na
rename Deh_c4_2 Deh_c4_High
rename Deh_c4_3 Deh_c4_Medium
rename Deh_c4_4 Deh_c4_Low

gen Deh_c4_Na_L1 = l.Deh_c4_Na
gen Deh_c4_High_L1 = l.Deh_c4_High
gen Deh_c4_Medium_L1 = l.Deh_c4_Medium
gen Deh_c4_Low_L1 = l.Deh_c4_Low

gen eduHighestC4 = deh_c4
gen eduHighestC4L1 = L1.deh_c4

gen eduHighestC4Na     = (deh_c4 == 0) if !missing(deh_c4)
gen eduHighestC4High   = (deh_c4 == 1) if !missing(deh_c4)
gen eduHighestC4Medium = (deh_c4 == 2) if !missing(deh_c4)
gen eduHighestC4Low    = (deh_c4 == 3) if !missing(deh_c4)

gen eduHighestC4NaL1     = (L1.deh_c4 == 0) if !missing(L1.deh_c4)
gen eduHighestC4HighL1   = (L1.deh_c4 == 1) if !missing(L1.deh_c4)
gen eduHighestC4MediumL1 = (L1.deh_c4 == 2) if !missing(L1.deh_c4)
gen eduHighestC4LowL1    = (L1.deh_c4 == 3) if !missing(L1.deh_c4)



gen Ded_L1 = l.ded
gen eduSampleFlag = ded
gen eduSampleFlagL1 = l.ded


tab dcpst, gen(Dcpst_)
rename Dcpst_1 Dcpst_Partnered
rename Dcpst_2 Dcpst_Single

gen demPartnerStatus = dcpst
gen demPartnerStatusL1 = L1.dcpst

gen demPartnerStatusPartnered = (dcpst == 1) if !missing(dcpst)
gen demPartnerStatusSingle = (dcpst == 2) if !missing(dcpst)

gen demPartnerStatusPartneredL1 = (L1.dcpst == 1) if !missing(L1.dcpst)
gen demPartnerStatusSingleL1 = (L1.dcpst == 2) if !missing(L1.dcpst)




tab les_c3, gen(Les_c3_)
rename Les_c3_1 Les_c3_Employed
rename Les_c3_2 Les_c3_Student
rename Les_c3_3 Les_c3_NotEmployed

gen Les_c3 = les_c3
gen L1les_c3 = l.les_c3

gen Les_c3_Employed = (les_c3 == 1) if !missing(les_c3)
gen Les_c3_Student = (les_c3 == 2) if !missing(les_c3)
gen Les_c3_NotEmployed = (les_c3 == 3) if !missing(les_c3)

gen labStatusC3 = les_c3
gen labStatusC3L1 = L1les_c3

gen labStatusC3Employed    = (les_c3 == 1) if !missing(les_c3)
gen labStatusC3Student     = (les_c3 == 2) if !missing(les_c3)
gen labStatusC3NotEmployed = (les_c3 == 3) if !missing(les_c3)

gen labStatusC3EmployedL1    = (L1.les_c3 == 1) if !missing(L1.les_c3)
gen labStatusC3StudentL1     = (L1.les_c3 == 2) if !missing(L1.les_c3)
gen labStatusC3NotEmployedL1 = (L1.les_c3 == 3) if !missing(L1.les_c3)



tab ydses_c5, gen(Ydses_c5_Q) 
gen Ydses_c5_Q1_L1 = l.Ydses_c5_Q1
gen Ydses_c5_Q2_L1 = l.Ydses_c5_Q2
gen Ydses_c5_Q3_L1 = l.Ydses_c5_Q3
gen Ydses_c5_Q4_L1 = l.Ydses_c5_Q4
gen Ydses_c5_Q5_L1 = l.Ydses_c5_Q5


gen Dnc = dnc
gen Dnc02 = dnc02

gen demNChild = dnc
gen demNChild0to2 = dnc02



gen Dnc1_plus=1 if dnc>=1
replace Dnc1_plus=0 if dnc==0
gen demChild1plus = Dnc1_plus


gen Dnc02_yes=1 if dnc02>0
replace Dnc02_yes=0 if dnc02==0
gen demChild0to2 = Dnc02_yes

gen Year_transformed = stm  
gen Year_transformed_sq = stm * stm 

gen demYearTransformed = stm
gen demYearTransformedSq = Year_transformed_sq

gen Y2011 = y2011
gen Y2012 = y2012  
gen Y2013 = y2013  
gen Y2014 = y2014 
gen Y2015 = y2015 
gen Y2016 = y2016
gen Y2017 = y2017
gen Y2018 = y2018
gen Y2019 = y2019  
gen Y2020 = y2020  
gen Y2021 = y2021 
gen Y2022 = y2022 
gen Y2023 = y2023
gen Y2024 = y2024

foreach y of numlist 11/24 {
    gen demYear20`y' = (demYear == `y')
	}

* 1. Create parents' income: use ypnbihs_dv: eq to market income in UK mod

preserve
keep idhh swv idperson ypnbihs_dv
rename idperson parent_id
rename ypnbihs_dv parent_ypnb

* Check that each parent is unique
isid idhh swv parent_id

* Create temporary file
tempfile parent_income
save `parent_income'

restore

* 2. CHECK THE TEMPORARY PARENT INCOME FILE

preserve
use `parent_income', clear
describe
duplicates list idhh swv parent_id
restore

* 3. mother income

preserve

keep idhh swv idperson idmother

* idperson remains the CHILD's ID
rename idmother parent_id

* Match child to mother
merge m:1 idhh swv parent_id using `parent_income', ///
    keepusing(parent_ypnb)

* Check matching
tab _merge

* Keep all children, including those whose mother was not matched
keep if _merge == 1 | _merge == 3

drop _merge

* Rename mother's income
rename parent_ypnb mother_ypnb

* Keep only variables needed for final merge
keep idhh swv idperson mother_ypnb

* Check that each child is unique
isid idhh swv idperson

* Save temporary mother file
tempfile mother_income
save `mother_income'

restore

* 4. Father income

preserve
keep idhh swv idperson idfather

* idperson remains the CHILD's ID
rename idfather parent_id

* Match child to father
merge m:1 idhh swv parent_id using `parent_income', ///
    keepusing(parent_ypnb)

* Check matching
tab _merge

* Keep all children, including those whose father was not matched
keep if _merge == 1 | _merge == 3

drop _merge

* Rename father's income
rename parent_ypnb father_ypnb

* Keep only variables needed for final merge
keep idhh swv idperson father_ypnb
* Check that each child is unique
isid idhh swv idperson

* Save temporary father file
tempfile father_income
save `father_income'

restore

* 5. Merge mother'sincome back to OG data

merge 1:1 idhh swv idperson using `mother_income', ///
    keepusing(mother_ypnb)

tab _merge

drop _merge

* 6. MERGE FATHER'S INCOME BACK TO ORIGINAL DATA

merge 1:1 idhh swv idperson using `father_income', ///
    keepusing(father_ypnb)

tab _merge

drop _merge

gen mother_lvl = sinh(mother_ypnb)
gen father_lvl = sinh(father_ypnb)
egen parents_lvl = rowtotal(mother_lvl father_lvl), missing
gen parents_ypnb = asinh(parents_lvl)


replace parents_ypnb=. if mother_ypnb==. & father_ypnb==.

xtset idperson swv
gen Parents_ypnb_L1=l.parents_ypnb

bysort swv: egen Parents_ypnb_q_L1 = xtile(Parents_ypnb_L1), nq(5)


tabulate Parents_ypnb_q_L1, generate(Parents_ypnb_L1)

rename Parents_ypnb_L11 Parents_ypnb_Q1_L1  
rename Parents_ypnb_L12 Parents_ypnb_Q2_L1
rename Parents_ypnb_L13 Parents_ypnb_Q3_L1
rename Parents_ypnb_L14 Parents_ypnb_Q4_L1
rename Parents_ypnb_L15 Parents_ypnb_Q5_L1


*generate if parents are in hh
*ssc install rangestat
gen parent_id = idfather
rangestat (count) father_match=idperson, by(swv idhh) interval(idperson parent_id parent_id)
gen father_in_hh = father_match > 0 & idfather != -9

replace parent_id = idmother
rangestat (count) mother_match=idperson, by(swv idhh) interval(idperson parent_id parent_id)

gen mother_in_hh = mother_match > 0 & idmother != -9
gen Parents_known = father_in_hh | mother_in_hh


xtset idperson swv
gen Parents_known_L1 = L.Parents_known



forvalues n=1(1)5{
gen Parents_known_Ydses_Q`n'_L1=Parents_known_L1*Ydses_c5_Q`n'_L1
}

forvalues n=1(1)5{
gen Parents_known_ypnb_Q`n'_L1=Parents_known_L1*Parents_ypnb_Q`n'_L1
}


/********************************** ESTIMATION ********************************/

* Run Stata programs to produce Excel file 
do "${dir_do}/programs.do" 

/****************** E1a: PROBABILITY OF REMAINING IN EDUCATION ****************/

xtset idperson swv

fre Dst if (dag >= 16 & dag <= 29) 

* Estimation Previous estimation l.Ydses_c5_Q2 l.Ydses_c5_Q3 l.Ydses_c5_Q4 l.Ydses_c5_Q5
* Considers as if respondents with no parental income known to be in Q1
*Dag_knot23 Dag_knot26 Not needed in IT case


probit Dst i.Dgn Dag Dag16  Ded_L1  ///
	    Parents_known_L1  Parents_known_ypnb_Q2_L1 Parents_known_ypnb_Q3_L1 Parents_known_ypnb_Q4_L1 Parents_known_ypnb_Q5_L1  $regions ///
	Year_transformed Year_transformed_sq Post2020 if ${e1a_if_condition} ///
	[pw=dwt], vce(robust)		
	
process_regression, domain("education") process("E1a") sheet("E1a") ///
	title("Process E1a: Prob. remain in education") ///
	gofrow(3) goflabel("E1a - Remain in education") ///
	ifcond("${e1a_if_condition}") probit	 	
	
/****************** E1b: PROBABILITY OF RETURNING TO EDUCATION ****************/
	
	
xtset idperson swv

fre der if (dag >= 16 & l.les_c4 != 4 & l.les_c4 != 2) 
replace der = . if der == -9

* Estimation l.Dnc02_yes_L1 l.Ydses_c5_Q2 l.Ydses_c5_Q3 l.Ydses_c5_Q4 l.Ydses_c5_Q5  Parents_known Parents_known_q2 Parents_known_q3 Parents_known_q4 Parents_known_q5 Parents_known_q1_L1 Parents_known_q2_L1 Parents_known_q3_L1 Parents_known_q4_L1 Parents_known_q5_L1 Parents_known_Ydses_q1_L1 Parents_known_Ydses_q2_L1 Parents_known_Ydses_q3_L1 Parents_known_Ydses_q4_L1 Parents_known_Ydses_q5_L1

probit der i.Dgn Dag Dag_sq li.Dcpst_Partnered li.Deh_c4_High ///
	 li.Deh_c4_Low li.Les_c3_NotEmployed li.Les_c3_Employed l.Dnc1_plus Parents_known_L1 Ydses_c5_Q2_L1 Ydses_c5_Q3_L1 Ydses_c5_Q4_L1 Ydses_c5_Q5_L1   ///
	 $regions Year_transformed Year_transformed_sq Y2015 Post2020 if ///
	 ${e1b_if_condition} [pw=dwt], vce(robust)
	 	 
process_regression, domain("education") process("E1b") sheet("E1b") ///
	title("Process E1b: Prob. return to education") ///
	gofrow(7) goflabel("E1b - Return to education") ///
	ifcond("${e1b_if_condition}") probit		


/****************** E2: EDUCATION ATTAINMENT WHEN LEAVE SCHOOL ****************/

fre deh_c3 if Dag >= 16 & l.les_c4 == 2 & les_c4!=2 

sort idperson swv
xtset idperson swv

gologit2 deh_c3_recoded i.Dgn Dag  $regions Year_transformed Post2020 if ${e2_if_condition} [pw=dwt], autofit 

process_gologit, domain("education") process("E2") sheet("E2a") ///
    title("Process E2: Educational Attainment When Leave School") ///
    gofrow(11) goflabel("E2 - Education attainment") ///
    outcomes(3) ///
    ifcond("${e2_if_condition}")

display "Education analysis complete!"
		 
cap log close
