# Who owns government bonds? Italian households, 2010-2022

A Stata analysis of which Italian households hold government bonds, using the Bank of Italy's Survey
on Household Income and Wealth (SHIW). Course project in Personal Finance, University of Padova, by
Sadra Mashhadijafari.

![Ownership by year, gender and income](figures/ownership_by_group.png)

## Results

- Income matters most. Nobody in the lowest income quintile owns bonds. In the linear model, the
  highest quintile is 16 percentage points more likely to own them than the lowest, other things equal.
- Ownership fell after 2010: from 13% to between 5% and 7% in later waves.
- Each extra household member lowers the probability by 2.5 percentage points.
- Gender and marital status show no significant effect in either model.

The full table is in [tables/regression_results.tex](tables/regression_results.tex).

## Method

- Sample: households whose reference person is 35 to 80 years old, with reported financial assets and
  positive net wealth. 1,131 observations over six survey waves.
- Outcome: 1 if the household holds government securities.
- Models: linear probability model and logit (average partial effects), both with robust standard
  errors.

## Limits

- The logit drops the 227 observations in the lowest quintile, because none of them owns bonds. It
  runs on 904 observations and cannot estimate the income effects, so use the linear model for those.
- Some households appear in several waves, but standard errors are not clustered by household. Survey
  weights are not used.

## Run it

Get the SHIW microdata from the
[Bank of Italy](https://www.bancaditalia.it/statistiche/tematiche/indagini-famiglie-imprese/bilanci-famiglie/index.html).
The do-file expects three extracts in `data/raw/`: `Data21_Demo.dta`, `Data21_Work.dta` and
`Data21_EcVar.dta`. Then, from this folder in Stata:

```stata
do do/analysis.do
```

The microdata are not included.
