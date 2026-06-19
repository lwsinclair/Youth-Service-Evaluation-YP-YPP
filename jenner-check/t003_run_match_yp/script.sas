/* t003_run_match_yp
 *
 * Source: "0 Libnames and macros.sas" — the run_match_yp_1 matching macro,
 * the core of the YP propensity-score matching model.
 *
 * The macro splits the scored population (score1) into the study group
 * (treat=1) and comparison group (treat=0), then forms candidate matches
 * with a proc sql cartesian self-join: a study member matches a comparison
 * member when the exact-match keys (refmth, hqual, age_det, ben_last6,
 * sch_prior6, tert_prior6) agree and the propensity scores fall within a
 * +/-0.03 band.
 *
 * In the full pipeline score1 is produced upstream by proc logistic
 * scoring the matched-eligible population read from the IDI. Here the macro
 * is exercised by a small synthetic score1 with the same column shape so
 * the matching join runs standalone. The study/comparison split is written
 * as two single-output DATA steps so the _-prefixed match keys stay on the
 * study side and the original key names stay on the comparison side; the
 * proc sql matching join (exact keys + the +/-0.03 pscore band) is
 * unchanged from file 0.
 */

%macro run_match_yp_1;
data score1;
	set score1;
	if unique_id=. then unique_id=0;
run;

********MATCHING******;
**Get the variables needed for the matching;
** study group: rename the matching keys to _-prefixed names;
data study_m(drop=treat rename=(snz_uid=_snz_uid refmth=_refmth female=_female age_det =_age_det age2 =_age2 ben_last6=_ben_last6 unique_id=_unique_id
        hqual=_hqual hqual2=_hqual2 region=_region region2=_region2 tert_prior6=_tert_prior6 sch_prior6=_sch_prior6 p_1=_pscore startdate=_startdate)) ;
	set score1(keep=snz_uid refmth treat female age_det age2  hqual region region2 tert_prior6 sch_prior6 startdate p_1 ben_last6 unique_id);
	if p_1~=.;
	if hqual in (3,6) then hqual2=2;
	else hqual2=hqual;
	if treat=1 then output study_m ;
run;

** comparison group: keep matching keys under original names, score as pscore;
data comparison_m(drop=treat rename=(p_1=pscore )) ;
	set score1(keep=snz_uid refmth treat female age_det age2  hqual region region2 tert_prior6 sch_prior6 startdate p_1 ben_last6 unique_id);
	if p_1~=.;
	if hqual in (3,6) then hqual2=2;
	else hqual2=hqual;
	if treat=0 then output comparison_m ;
run;

proc sql ;
  create table matchesa as
  select *
  from study_m a, comparison_m b
  where	a._refmth=b.refmth and
   		a._hqual=b.hqual and
   		a._age_det=b.age_det and
		a._ben_last6=ben_last6 and
		a._sch_prior6=sch_prior6 and
		a._tert_prior6=tert_prior6 and
  		a._pscore+0.03 >= b.pscore  and
        a._pscore-0.03 <= b.pscore
  order by _snz_uid, _unique_id, snz_uid;
quit;
%mend run_match_yp_1;

/* --- synthetic scored population with the columns the macro reads --- */
data score1;
  input snz_uid refmth treat female age_det age2 hqual region region2
        tert_prior6 sch_prior6 startdate :date9. p_1 ben_last6 unique_id;
  format startdate date9.;
  datalines;
1001 167 1 1 17 289 1 2 2 0 1 01FEB2012 0.42 1 .
1002 167 1 0 17 289 1 2 2 0 1 01FEB2012 0.55 1 .
1003 167 1 1 17 289 3 9 9 1 0 01FEB2012 0.30 0 .
2001 167 0 1 17 289 1 2 2 0 1 01FEB2012 0.40 1 .
2002 167 0 0 17 289 1 4 4 0 1 01FEB2012 0.44 1 .
2003 167 0 1 17 289 1 5 5 0 1 01FEB2012 0.70 1 .
2004 167 0 1 17 289 6 9 9 1 0 01FEB2012 0.31 0 .
2005 167 0 0 17 289 1 2 2 0 1 01FEB2012 0.58 1 .
;
run;

%run_match_yp_1;

title "YP matching: study-comparison candidate pairs within +/-0.03 pscore";
proc print data=matchesa;
  var _snz_uid _pscore snz_uid pscore _refmth _hqual _age_det;
run;

proc sql;
  create table match_counts as
  select _snz_uid, count(*) as n_candidates
  from matchesa
  group by _snz_uid
  order by _snz_uid;
quit;

proc print data=match_counts; run;
