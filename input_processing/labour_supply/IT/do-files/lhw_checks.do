
//check hours of work after all the drops but before reshape into a long format 
version 14

global graphs "D:\Dasha\ESSEX\ESPON 2024\IT\labour_supply\results\hours"


use "D:\Dasha\ESSEX\ESPON 2024\IT\labour_supply\data\beforeReshape.dta", clear
keep if (dag>=16 & dag <=75)   

* independent singles 

histogram lhw if dgn==1 & temp_singles_indep==1 , percent subtitle("Independent singles, men") ylabel(0(10)60) xlabel(0(5)60)
graph export "${graphs}/lhw_temp_singles_indep_1.png", as(png) replace

histogram lhw if dgn==0 & temp_singles_indep==1 , percent subtitle("Independent singles, women") ylabel(0(10)60) xlabel(0(5)60)
graph export "${graphs}/lhw_temp_singles_indep_0.png", as(png) replace

* couple

histogram lhw if dgn==1 & temp_couples ==1, percent subtitle("Couples with two flexible, men") ylabel(0(10)60) xlabel(0(5)60)
graph export "${graphs}/lhw_temp_couples_1.png", as(png) replace

histogram lhw if dgn==0 & temp_couples ==1, percent subtitle("Couples with two flexible, women") ylabel(0(10)60) xlabel(0(5)60)
graph export "${graphs}/lhw_temp_couples_0.png", as(png) replace

* single with dependent 

histogram lhw if dgn==1 & temp_singles_dep==1, percent subtitle("Singles with dependent, men") ylabel(0(10)60) xlabel(0(5)60)
graph export "${graphs}/lhw_temp_singles_dep_1.png", as(png) replace

histogram lhw if dgn==0 & temp_singles_dep==1, percent subtitle("Singles with dependent, women") ylabel(0(10)60) xlabel(0(5)60)
graph export "${graphs}/lhw_temp_singles_dep_0.png", as(png) replace


* adult children 

use "D:\Dasha\ESSEX\ESPON 2024\PL\labour_supply\data\beforeReshape-dropped_sample.dta", clear
keep if (dag>=16 & dag <=75)  

histogram lhw if dgn==1, percent subtitle("Adult children, men") ylabel(0(10)60) xlabel(0(5)60)
graph export "${graphs}/lhw_adultch_1.png", as(png) replace

histogram lhw if dgn==0, percent subtitle("Adult children, women") ylabel(0(10)60) xlabel(0(5)60)
graph export "${graphs}/lhw_adultch_0.png", as(png) replace

