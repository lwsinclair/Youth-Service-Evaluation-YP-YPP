/* t002_childhood_proportions
 *
 * Source: "3 YPP YP - Create descriptive variables.sas" — the proc format
 * blocks bendur / osdur / nbrnot and the childhood-history derivation in
 * the compile2 macro.
 *
 * The pipeline summarises a child's benefit and overseas history as a
 * proportion of days lived (days_since_birth, derived with intnx) and then
 * buckets that proportion with the bendur / osdur formats; counts of care
 * and protection events are bucketed with nbrnot. Reproduced here verbatim
 * on a small synthetic per-child slice so the derivation and the
 * put()-into-category step run standalone (the IDI source datasets the
 * full step reads are not part of this repository).
 */

/* --- formats, verbatim from file 3 --- */
proc format;
	value bendur
		.,low-0='anone  '
		0<-.10='b1-9%'
		.10<-.25='c10-24%'
		.25<-.50='d25-49%'
		.50<-.75='e50-74%'
		.75<-high='f75+%';

	value osdur
		.,low-<.10='a<10%  '
		.10-<.50='b10-<50%'
		.50-<.74999='c50-<75%'
		.74999<-high='d75%+ ';

	value nbrnot
		.,low-0='aNone '
		1-2='b1-2'
		3-9='c3-9'
		10-high='d10+';
run;

/* --- synthetic per-child history slice --- */
data annual;
  input snz_uid dob :date9. to_age
        X_ch_total_da_onben_sum X_os_da_sum X_child_not_sum;
  format dob date9.;
  datalines;
1 15JAN1997 17 0     0    0
2 03MAR1996 17 2400  120  3
3 22JUL1995 17 5100  900  11
4 09SEP1997 14 1500  60   1
5 30NOV1996 16 365   30   2
6 12FEB1998 15 6200  4800 9
;
run;

/* --- derivation + classification, mirroring compile2 --- */
data childhood;
  set annual;
  currentdate = intnx('YEAR', dob, to_age + 1, 'S') - 1;
  days_since_birth = currentdate - dob;

  X_prop_onben_aschild     = X_ch_total_da_onben_sum / days_since_birth;
  X_prop_onben_aschild_cat = put(X_prop_onben_aschild, bendur.);
  X_years_onben_as_child   = round((X_ch_total_da_onben_sum / 365), 0.1);
  X_ever_onben_aschild     = X_ch_total_da_onben_sum > 0;

  X_prop_os_aschild        = X_os_da_sum / days_since_birth;
  X_prop_os_aschild_cat    = put(X_prop_os_aschild, osdur.);

  X_child_not_cat          = put(X_child_not_sum, nbrnot.);

  put snz_uid= days_since_birth= X_prop_onben_aschild_cat=
      X_prop_os_aschild_cat= X_child_not_cat=;
run;

proc freq data=childhood;
  tables X_prop_onben_aschild_cat X_prop_os_aschild_cat X_child_not_cat / nocum;
run;
