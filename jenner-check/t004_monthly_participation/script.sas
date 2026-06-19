/* t004_monthly_participation
 *
 * Source: "3 YPP YP - Create descriptive variables.sas" — the
 * spell-to-monthly expansion that turns each participation spell
 * (startdate..enddate) into per-month participation indicators
 * (ypypp_id_) and days-in-month counts (ypypp_da_), followed by the
 * proc summary nway idmin that sums them to one record per person.
 *
 * The window-overlap day count (the four startdate/enddate vs
 * start_window/end_window cases driven by intnx month beginning/end) is
 * reproduced verbatim from file 3. The full pipeline runs 90 monthly
 * windows over the IDI participation file; here the window is collapsed to
 * a compact 6-month span (Jan..Jun 2012) over a synthetic spell file so
 * the expansion and the proc summary aggregation run standalone.
 */

%let start = '01Dec2011'd;   /* a month earlier, as in file 3 */
%let first = 2;              /* first window index = Jan 2012 */
%let last  = 7;             /* last window index  = Jun 2012 */

** synthetic participation spells (one or more rows per person);
data all_participants2;
  input snz_uid startdate :date9. enddate :date9. additional_service_data $;
  format startdate enddate date9.;
  datalines;
1 15JAN2012 20MAR2012 Y
2 01FEB2012 30JUN2012 N
3 10APR2012 25APR2012 Y
;
run;

** expand each spell into monthly indicators and day counts;
data ypypp_month_temp(drop=ind i days start_window end_window);
  set all_participants2;
  format start_window end_window date9.;
  array ypypp_id_(*) ypypp_id_%eval(&first-1)-ypypp_id_&last;
  array ypypp_da_(*) ypypp_da_%eval(&first-1)-ypypp_da_&last;

  do ind=&first-1 to &last;
    i=ind-&first+2;
    ypypp_id_(i)=0;
    ypypp_da_(i)=0;

    * overwriting start and end window as interval equal to one month;
    start_window=intnx("month",&start.,i-1,"beginning");
    * start is beg of the month;
    end_window=intnx("month",&start.,i-1,"end");
    * end is end of the month;
    if not((startdate > end_window) or (enddate < start_window)) then do;
      ypypp_id_(i)=1;

      if (startdate <= start_window) and (enddate > end_window) then
        days=(end_window-start_window)+1;
      else if (startdate <= start_window) and (enddate <= end_window) then
        days=(enddate-start_window)+1;
      else if (startdate > start_window) and (enddate <= end_window) then
        days=(enddate-startdate)+1;
      else if (startdate > start_window) and (enddate > end_window) then
        days=(end_window-startdate)+1;
      ypypp_da_(i)=days*ypypp_id_(i);
    end;
  end;
run;

proc summary data=ypypp_month_temp nway idmin;
  class snz_uid startdate;
  id additional_service_data;
  var ypypp_id_%eval(&first-1)-ypypp_id_&last ypypp_da_%eval(&first-1)-ypypp_da_&last;
  output out=ypyppTEMP(drop=_:) sum=;
run;

title "Monthly participation indicators and day counts per person";
proc print data=ypyppTEMP;
run;
