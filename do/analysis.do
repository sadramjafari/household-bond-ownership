* Who owns government bonds? Italian households, 2010-2022
* Author: Sadra Mashhadijafari
* Course project, Personal Finance, University of Padova
* Run from the repository root: do do/analysis.do 

* ************************************************************************************** * 
*                                     Set The Paths
* ************************************************************************************** * 
global pathtoraw "data/raw"
global pathtonew "data/new"
global pathtofig "figures"
global pathtotab "tables"
global pathtolog "logs"
cap mkdir "$pathtonew"
cap mkdir "$pathtolog"

* ************************************************************************************** * 
*                                         Log
* ************************************************************************************** * 

cap log using "$pathtolog/analysis.log" , replace 

* ************************************************************************************** * 
*                                     Import and Label Variables 
* ************************************************************************************** * 
* Labeling variables based on Methodological Notes

* ************************************************************************************** * 
* 1. DEMOGRAPHICS DATASET
* **************************************************************************************

use "$pathtoraw/Data21_Demo.dta" , clear

label variable nquest "Questionnaire Number"
label variable nord   "Individual Order Number"
label variable sex    "Gender"
label variable staciv "Civil Status"
label variable studio "Education Level"
label variable ireg   "Regional Code"
label variable ncomp  "Number of Household Components"
label variable eta    "Age"
label variable nperc  "Number/Percentage of Income Earners"
label variable area3  "Municipality Size Class (3 categories)"
label variable area5  "Municipality Size Class (5 categories)"
label variable Year   "Survey Year"

save "$pathtonew/Demo_labeled.dta", replace

* ************************************************************************************** * 
* 2. WORK/LABOR DATASET
* **************************************************************************************

use "$pathtoraw/Data21_Work.dta" , clear

label variable nquest "Questionnaire Number"
label variable nord   "Individual Order Number"
label variable qual   "Professional Qualification"
label variable sett   "Sector of Activity"
label variable Year   "Survey Year"

save "$pathtonew/Work_labeled.dta", replace

* ************************************************************************************** * 
* 3. ECONOMIC VARIABLES DATASET
* ************************************************************************************** * 

use "$pathtoraw/Data21_EcVar.dta" , clear

label variable nquest "Questionnaire Number"
label variable Year   "Survey Year"

* Real Assets (AR)
label variable ar     "Real Assets (Total)" 
label variable ar1    "Real Estate" 
label variable ar2    "Business Equity" 
label variable ar3    "Valuables" 

* Financial Assets (AF)
label variable af     "Financial Assets (Total)" 
label variable af1    "Deposits" 
label variable af2    "Government Securities" 
label variable af3    "Other Securities" 
label variable af4    "Trade Credit/Credit due from households" 

* Financial Liabilities (PF)
* PF is not in the file: PF = PF1 + PF2 + PF3, missing components count as 0
egen double pf = rowtotal(pf1 pf2 pf3)
label variable pf     "Financial Liabilities (Total)" 
label variable pf1    "Liabilities to Banks/Financial Companies" 
label variable pf2    "Trade Debt" 
label variable pf3    "Liabilities to other households" 

* Aggregates
label variable w      "Net Wealth (AR + AF - PF)" 
label variable y      "Net Disposable Income" 

save "$pathtonew/EcVar_labeled.dta", replace

* ************************************************************************************** * 
* 4. MERGE DATASETS
* ************************************************************************************** *
use "$pathtonew/Demo_labeled.dta", clear

* Work variables: one row per household and year
merge 1:1 nquest nord Year using "$pathtonew/Work_labeled.dta"
drop _merge

* Economic variables: one row per household and year
merge m:1 nquest Year using "$pathtonew/EcVar_labeled.dta"
drop _merge

* ************************************************************************************** * 
* 5. SAMPLE
* ************************************************************************************** *
* Age 35 to 80
keep if eta >= 35 & eta <= 80

* Financial assets reported
keep if !missing(af)

* Positive net wealth
keep if w > 0

save "$pathtonew/Final_Project_Master.dta", replace

* ************************************************************************************** * 
* 6. FIGURE
* ************************************************************************************** * 
use "$pathtonew/Final_Project_Master.dta", clear
* -------------------------------------------------------------------------------------- *
* 6.1 Generate Variables for Analysis
* -------------------------------------------------------------------------------------- *

* Owner = positive amount in government securities (af2)
gen has_gov_bonds = 0
replace has_gov_bonds = 1 if af2 > 0 & !missing(af2)
label variable has_gov_bonds "Share of People Owning Govt Bonds"

* Quintiles of net disposable income
xtile inc_quintile = y, nq(5)
label variable inc_quintile "Total Net Income Quintile"

* -------------------------------------------------------------------------------------- *
* 6.2 Create Individual Graphs
* -------------------------------------------------------------------------------------- *

* By survey year
graph bar (mean) has_gov_bonds, over(Year) ///
    ytitle("Share of Owners") ///
    title("By Survey Year") ///
    bar(1, color(navy)) ///
    name(g_year, replace)

* By gender (1 = male, 2 = female)
graph bar (mean) has_gov_bonds, over(sex) ///
    ytitle("Share of Owners") ///
    title("By Gender") ///
    bar(1, color(maroon)) ///
    name(g_sex, replace)

* By income quintile
graph bar (mean) has_gov_bonds, over(inc_quintile) ///
    ytitle("Share of Owners") ///
    title("By Income Quintile") ///
    bar(1, color(forest_green)) ///
    name(g_quintile, replace)

* -------------------------------------------------------------------------------------- *
* 6.3 Combine and Export
* -------------------------------------------------------------------------------------- *

graph combine g_year g_sex g_quintile, ///
    title("Share of People Owning Government Bonds") ///
    subtitle("Analysis by Year, Gender, and Income") ///
    note("Source: Bank of Italy, SHIW. Own calculations.") ///
    name(final_figure, replace)

graph export "$pathtofig/ownership_by_group.png", replace

* ************************************************************************************** * 
* 7. REGRESSION ANALYSIS
* ************************************************************************************** *

* -------------------------------------------------------------------------------------- *
* 7.1 Variables
* -------------------------------------------------------------------------------------- *

* Male
gen male = 0
replace male = 1 if sex == 1
label variable male "Male"

* High school diploma or higher (studio: 4 = high school, 5 = university)
gen high_school = 0
replace high_school = 1 if studio >= 4 & !missing(studio)
label variable high_school "High School Diploma+"

* Married
gen married = 0
replace married = 1 if staciv == 1
label variable married "Married"

* Employment status (qual: 1-3 = employee, 4-5 = self-employed, missing = not employed)
gen job_cat = .
replace job_cat = 1 if qual <= 3
replace job_cat = 2 if qual > 3 & !missing(qual)
replace job_cat = 3 if missing(qual)
label define lbl_job 1 "Worker" 2 "Self-Employed" 3 "Not Employed"
label values job_cat lbl_job
label variable job_cat "Employment Status"

* -------------------------------------------------------------------------------------- *
* 7.2 Linear Probability Model (LPM)
* -------------------------------------------------------------------------------------- *

reg has_gov_bonds male c.eta##c.eta high_school ncomp nperc married ///
    ib1.area3 ib1.job_cat ib1.inc_quintile ib2010.Year, robust

estimates store model_lpm

* -------------------------------------------------------------------------------------- *
* 7.3 Logit Model and Average Partial Effects (APE)
* -------------------------------------------------------------------------------------- *
* No household in the lowest quintile owns bonds, so Stata drops those 227 observations
* and the logit cannot estimate income effects. The quintiles stay in for comparison.
logit has_gov_bonds male c.eta##c.eta high_school ncomp nperc married ///
      ib1.area3 ib1.job_cat ib1.inc_quintile ib2010.Year, robust

* Average partial effects
margins, dydx(*) post
estimates store model_logit_ape

* -------------------------------------------------------------------------------------- *
* 7.4 Table
* -------------------------------------------------------------------------------------- *

cap which estout
if _rc {
    display "Installing estout package..."
    ssc install estout
}
esttab model_lpm model_logit_ape using "$pathtotab/regression_results.tex", ///
    replace ///
    title("Probability of Owning Government Bonds") ///
    cells(b(star fmt(3)) se(par fmt(3))) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    label ///
    mtitles("LPM" "Logit (APE)") ///
    addnotes("Standard errors in parentheses. * p<0.1, ** p<0.05, *** p<0.01") ///
    booktabs alignment(D{.}{.}{-1}) 

log close