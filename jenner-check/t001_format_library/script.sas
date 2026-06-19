/* t001_format_library
 *
 * Source: "9 YP - Describe matched treatment and control groups and
 * activities.sas" — the proc format block that defines the publication
 * value formats (region, nzdep, agelsch, nschool, months, earnings).
 *
 * The publication tables in the Youth Service evaluation bucket
 * continuous and coded characteristics into the categories below. The
 * pipeline applies these formats with put() to build the categorical
 * variables used in the profile tables (the same put()-into-category
 * pattern used throughout file 3's compile2 macro). In the full pipeline
 * the input is the matched treatment/comparison sample read from the IDI;
 * here the same formats are applied to a small synthetic sample with the
 * same column shape so the classification logic runs standalone.
 */

/* --- formats, verbatim from file 9 --- */
proc format;
value agelsch
.='NA'
1-15='LT16'
16='16'
17='17'
18='18'
19-high='19+';

value nzdep
1-2='1-2'
3-4='3-4'
5-6='5-6'
7-8='7-8'
9-10='9-10'
99='NA';

value nschool
.,0,1='0-1'
2='2'
3='3'
4-high='4+';

value months
0,.='aNone'
1-6='b1-6mths'
7-12='c7-12mths'
13-18='d13-18mths';

value earnings
.,0='aNone'
.0001-<500='bLT$500'
500-<1000='cLT$1000'
1000-<2500='dLT$2500'
2500-high='dGT$2500';

value region
1='Northland'
2='Auckland'
3='Waikato'
4='Bay of Plenty'
5='Gisborne'
6='Hawkes Bay'
7='Taranaki'
8=	'Manawatu-Wanganui'
9=	'Wellington'
12=	'West Coast'
13=	'Canterbury'
14=	'Otago'
15=	'Southland'
16=	'Tasman'
17=	'Nelson'
18=	'Marlborough'
99=	'NA';
run;

/* --- synthetic matched-sample slice (same column shape as all_model) --- */
data all_model;
  input treat region age_when_left_sch nzdep nschools
        mths_ben_last18 mean_earn_last6;
  datalines;
1 2 17 7 3 4 850
1 1 16 9 2 6 0
1 13 18 5 4 12 1500
0 9 19 3 5 0 2750
0 2 17 8 1 8 480
0 5 16 10 3 14 990
1 14 18 6 4 2 1200
0 2 15 4 2 18 0
1 9 17 5 3 6 600
0 13 19 2 6 10 3100
;
run;

/* --- build the categorical profile variables via put(), as the
 *     pipeline does, then tabulate the resulting categories --- */
data profile;
  set all_model;
  c_region    = put(region,           region.);
  c_nzdep     = put(nzdep,             nzdep.);
  c_agelsch   = put(age_when_left_sch, agelsch.);
  c_nschool   = put(nschools,          nschool.);
  c_months    = put(mths_ben_last18,   months.);
  c_earnings  = put(mean_earn_last6,   earnings.);
run;

proc sort data=profile;
  by treat;
run;

proc freq data=profile;
  tables c_region c_nzdep c_agelsch c_nschool c_months c_earnings / nocum;
  by treat;
run;
