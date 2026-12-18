***************************************************************************************
* PROJECT: ESPON: construct a cross-sectional panel dataset deom EU-SILC database 
* **************************************************************************************
version 14 
clear
set logtype smcl
set more off
set mem 200m
set type double

*open original SILC dataset in Stata 
insheet using "D:\Dasha\ESSEX\ESPON 2024\IT\labour_supply\data\EU-SILC-2019-orig\UDB_cIT19P.csv", clear 
//save "D:\Dasha\ESSEX\ESPON 2024\IT\labour_supply\data\UDB_cIT19P.dta", replace

/*add additional variables from original EU-SILC */
//use "D:\Dasha\ESSEX\ESPON 2024\PL\labour_supply\data\UDB_cPL19P.dta", clear 
/*rename idperson_e idperson 
rename idhh_e idhh 
rename dgn_e dgn 
rename dag_e dag 
rename drgn1_e drgn1
*/
gen double idhh = px030
gen double idperson = pb030
qui count
display in y "P-FILE - number of observations: " r(N)
sort idhh idperson 


/**********************************Health status*******************************/
fre ph010
/*
dhe -- Health status
				
Freq.	Percent	Valid	Cum.
				
Valid   1 Poor              538	1.40	1.45	1.45
2 Fair             2362	6.16	6.37	7.82
3 Good             8122	21.19	21.91	29.73
4 Very good       20391	53.20	55.01	84.74
5 Excellent        5656	14.76	15.26	100.00
Total             37069	96.72	100.00	          
Missing .                  1258	3.28		          
Total                     38327	100.00		          

code negative values to missing, reverse code so 5 = excellent and higher number means better health
*/

recode ph010 (5 = 1 "Poor") ///
	(4 = 2 "Fair") ///
	(3 = 3 "Good") ///
	(2 = 4 "Very good") ///
	(1 = 5 "Excellent") ///
	, into(dhe)
la var dhe "Health status"
fre dhe 

keep idperson idhh dhe 
sort idhh idperson
distinct idhh
/*
       |        Observations
       |      total   distinct
-------+----------------------
  idhh |      38327      20831
*/
sum idhh 
/*  Variable |        Obs        Mean    Std. Dev.       Min        Max
-------------+---------------------------------------------------------
        idhh |     38,327     1516768    876546.4        100    3028200
*/

save "D:\Dasha\ESSEX\ESPON 2024\IT\labour_supply\data\temp_dhe.dta", replace
