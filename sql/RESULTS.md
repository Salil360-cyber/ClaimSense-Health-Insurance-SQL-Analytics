# Query results (PostgreSQL 16), run in file order after loading the data

### Q2.1 Row counts
```
table_name     | row_count 
--------------------+-----------
 hospitals          |       280
 diagnoses          |        25
 claims_raw_dec2025 |       823
 claims             |     14514
 claim_status_log   |     61914
 members            |     60000
 policies           |     86875
 premium_payments   |    294130
(8 rows)

```

### Q2.2 Date range of claims
```
first_admission | last_admission | members_with_claims 
-----------------+----------------+---------------------
 2024-01-07      | 2025-11-30     |               12644
(1 row)

```

### Q2.3 Nulls by status
```
claim_status    | claims | has_approved_amount | has_decision 
--------------------+--------+---------------------+--------------
 Approved           |  10997 |               10997 |        10997
 Rejected           |   1819 |                1819 |         1819
 Partially approved |   1626 |                1626 |         1626
 Pending            |     72 |                   0 |            0
(4 rows)

```

### Q2.4 Log rows whose claim is missing
```
claims_missing 
----------------
            778
(1 row)

```

### Q2.5 Sanity checks
```
approved_more_than_claimed | discharge_before_admission | decided_before_submitted 
----------------------------+----------------------------+--------------------------
                          0 |                          0 |                        0
(1 row)

```

### Q3.1 Raw feed: rows, unique claims, duplicates
```
raw_rows | unique_claims | duplicate_rows 
----------+---------------+----------------
      823 |           778 |             45
(1 row)

```

### Q3.2 Messy values
```
claim_status     | count 
---------------------+-------
 Approved            |   278
 Pending             |   216
 Approved            |    47
 Rejected            |    43
 approved            |    41
 Partially approved  |    40
 pending             |    40
 PENDING             |    33
 Pending             |    24
 APPROVED            |    21
 REJECTED            |    10
 rejected            |    10
 partially approved  |     7
 PARTIALLY APPROVED  |     6
 Partially approved  |     4
 Rejected            |     3
(16 rows)

```

### Q3.3 Clean preview
```
claim_status    |  claim_type   | count 
--------------------+---------------+-------
 Approved           | Cashless      |   326
 Approved           | Reimbursement |    41
 Partially approved | Cashless      |    51
 Partially approved | Reimbursement |     2
 Pending            | Cashless      |    53
 Pending            | Reimbursement |   245
 Rejected           | Cashless      |    57
 Rejected           | Reimbursement |     3
(8 rows)

```

### Q3.4 Insert clean December claims
```
INSERT 0 778

```

### Q3.5 After load
```
total_claims | december_claims | log_claims_missing 
--------------+-----------------+--------------------
        15292 |             778 |                  0
(1 row)

```

### Q4.1 Headline numbers
```
claims | total_claimed | total_approved | avg_claimed | paid_pct_of_claimed 
--------+---------------+----------------+-------------+---------------------
  15292 |    1995775000 |     1415866100 |      130511 |                73.0
(1 row)

```

### Q4.2 Status mix
```
claim_status    | claims | pct  
--------------------+--------+------
 Approved           |  11364 | 74.3
 Rejected           |   1879 | 12.3
 Partially approved |   1679 | 11.0
 Pending            |    370 |  2.4
(4 rows)

```

### Q4.3 Claims per month (2025)
```
month    | claims | approved 
------------+--------+----------
 2025-01-01 |    803 | 78555300
 2025-02-01 |    687 | 62926500
 2025-03-01 |    908 | 82680200
 2025-04-01 |    883 | 85764400
 2025-05-01 |    885 | 86619900
 2025-06-01 |   1006 | 97808600
 2025-07-01 |    999 | 97547900
 2025-08-01 |    953 | 94281700
 2025-09-01 |    961 | 95980900
 2025-10-01 |    904 | 86001100
 2025-11-01 |    900 | 85733600
 2025-12-01 |    778 | 42904500
(12 rows)

```

### Q4.4 Cashless vs reimbursement
```
claim_type   | claims | avg_claimed | share_pct 
---------------+--------+-------------+-----------
 Reimbursement |   5601 |      126341 |      36.6
 Cashless      |   9691 |      132921 |      63.4
(2 rows)

```

### Q4.5 By diagnosis category
```
category     | claims | avg_claimed | total_approved | rejection_rate_pct 
-----------------+--------+-------------+----------------+--------------------
 Orthopaedic     |   1617 |      321055 |      363978800 |               14.5
 Cardiac         |   1384 |      371879 |      311176700 |               16.1
 General surgery |   2229 |       91797 |      164933800 |               14.7
 Infectious      |   4490 |       41955 |      163441300 |                7.7
 Respiratory     |   2104 |       83047 |      140174400 |               14.4
 Cancer          |    325 |      445703 |       79838000 |               15.5
 Metabolic       |    742 |       80967 |       48487100 |               15.2
 Maternity       |    717 |       80368 |       45945900 |               15.3
 Renal           |   1085 |       48929 |       43044500 |               13.7
 Neuro           |    118 |      491398 |       37749300 |                8.3
 Eye             |    481 |       42821 |       17096300 |               12.2
(11 rows)

```

### Q4.6 Rejection reasons
```
rejection_reason      | claims | amount_rejected 
---------------------------+--------+-----------------
 Waiting period            |    844 |       133269700
 Not covered               |    366 |        50450200
 Documents missing         |    312 |        36087800
 Non-disclosure of illness |    259 |        37606600
 Policy not active         |     98 |        13005400
(5 rows)

```

### Q5.1 Loss ratio by plan
```
plan   | premium_collected | claims_paid | loss_ratio_pct 
----------+-------------------+-------------+----------------
 Silver   |         553223500 |   568946900 |          102.8
 Gold     |         723053596 |   565571300 |           78.2
 Platinum |         522603534 |   281347900 |           53.8
(3 rows)

```

### Q5.2 Loss ratio by city tier
```
city_tier | premium_collected | claims_paid | loss_ratio_pct 
-----------+-------------------+-------------+----------------
 Tier 1    |        1172843592 |   977622500 |           83.4
 Tier 2    |         503315326 |   345298900 |           68.6
 Tier 3    |         122721712 |    92944700 |           75.7
(3 rows)

```

### Q5.3 Premium collection buckets
```
bucket           | instalments | pct  | amount_outstanding 
----------------------------+-------------+------+--------------------
 1. On time (within 5 days) |      221363 | 75.3 |                   
 2. Late 6-30 days          |       45620 | 15.5 |                   
 3. Very late 30+ days      |       18234 |  6.2 |                   
 4. Unpaid                  |        8913 |  3.0 |           56512356
(4 rows)

```

### Q5.4 Renewal rate by sales channel
```
sales_channel | renewed | lapsed | renewal_rate_pct 
---------------+---------+--------+------------------
 Agent         |   12977 |   4631 |             73.7
 Bancassurance |    8185 |   3461 |             70.3
 Online        |    5713 |   4156 |             57.9
(3 rows)

```

### Q5.5 Do late payers lapse more?
```
payer_type          | policies | renewal_rate_pct 
------------------------------+----------+------------------
 Always paid within 30 days   |    27434 |             70.2
 Paid very late at least once |    11689 |             65.3
(2 rows)

```

### Q6.1 Length of stay vs expected
```
diagnosis    | expected_days | actual_avg_days | claims 
----------------+---------------+-----------------+--------
 Bypass surgery |             9 |             8.9 |    446
 Cancer surgery |             8 |             7.9 |    169
 Stroke         |             8 |             7.7 |    118
 Spine surgery  |             6 |             6.0 |    559
 COVID-19       |             6 |             6.0 |    741
(5 rows)

```

### Q6.2 Median and 90th percentile claim by category
```
category     | median_claim | p90_claim 
-----------------+--------------+-----------
 Neuro           |       462750 |    649420
 Cancer          |       401100 |    869700
 Cardiac         |       324950 |    771810
 Orthopaedic     |       305800 |    546300
 General surgery |        87100 |    133720
 Respiratory     |        82300 |    147140
 Metabolic       |        77000 |    114380
 Maternity       |        70300 |    135500
 Renal           |        43200 |     81460
 Eye             |        40800 |     60100
 Infectious      |        39200 |     63710
(11 rows)

```

### Q6.3 Top 3 hospitals per city by approved amount (Mumbai shown)
```
city  |             hospital_name             | approved | claims | rnk 
--------+---------------------------------------+----------+--------+-----
 Mumbai | Prime Medical Centre, Mumbai          | 16164400 |    157 |   1
 Mumbai | Hope Medical Centre, Mumbai           | 15111000 |    158 |   2
 Mumbai | Metro Multispecialty Hospital, Mumbai | 14791200 |    145 |   3
(3 rows)

```

### Q6.4 Network vs non-network hospitals
```
hospital_group | claims | avg_claimed | cashless_pct 
----------------+--------+-------------+--------------
 Non-network    |   3893 |      123284 |          0.0
 Network        |  11399 |      132979 |         85.0
(2 rows)

```

### Q7.1 Monthly paid claims: running total and month-on-month change (2025)
```
month    | approved | running_total | prev_month | mom_change_pct 
------------+----------+---------------+------------+----------------
 2025-01-01 | 78555300 |      78555300 |            |               
 2025-02-01 | 62926500 |     141481800 |   78555300 |          -19.9
 2025-03-01 | 82680200 |     224162000 |   62926500 |           31.4
 2025-04-01 | 85764400 |     309926400 |   82680200 |            3.7
 2025-05-01 | 86619900 |     396546300 |   85764400 |            1.0
 2025-06-01 | 97808600 |     494354900 |   86619900 |           12.9
 2025-07-01 | 97547900 |     591902800 |   97808600 |           -0.3
 2025-08-01 | 94281700 |     686184500 |   97547900 |           -3.3
 2025-09-01 | 95980900 |     782165400 |   94281700 |            1.8
 2025-10-01 | 86001100 |     868166500 |   95980900 |          -10.4
 2025-11-01 | 85733600 |     953900100 |   86001100 |           -0.3
 2025-12-01 | 42904500 |     996804600 |   85733600 |          -50.0
(12 rows)

```

### Q7.2 Each member's claims in order, with gap since previous claim
```
member_id | claim_id | admission_date | claim_no | days_since_prev 
-----------+----------+----------------+----------+-----------------
 M139584   | C010030  | 2024-11-04     |        1 |                
 M139584   | C010029  | 2025-04-08     |        2 |             155
 M139584   | C010031  | 2025-09-18     |        3 |             163
 M139584   | C010032  | 2025-11-17     |        4 |              60
 M139584   | C010033  | 2025-11-23     |        5 |               6
(5 rows)

```

### Q7.3 Quartiles of claimants by amount
```
quartile | members |  claimed   | share_pct 
----------+---------+------------+-----------
        1 |    3313 | 1337028600 |      67.0
        2 |    3312 |  357150600 |      17.9
        3 |    3312 |  198363200 |       9.9
        4 |    3312 |  103232600 |       5.2
(4 rows)

```

### Q8.1 Claims within 30 days of policy start that were still paid
```
early_claims | early_and_paid | paid_non_infectious_amount | paid_non_infectious 
--------------+----------------+----------------------------+---------------------
         1660 |            797 |                   56955800 |                 348
(1 row)

```

### Q8.2 Members with 3 claims inside 60 days
```
members_flagged 
-----------------
              44
(1 row)

```

### Q8.3 Hospitals charging far above their city average (min 20 claims)
```
hospital_name          |  city  | claims | avg_claim | city_avg | ratio 
---------------------------------+--------+--------+-----------+----------+-------
 Lifeline Nursing Home, Gondia   | Gondia |    120 |    246882 |    89680 |  2.75
 Shree Sai Care Hospital, Nashik | Nashik |    138 |    243185 |   107011 |  2.27
(2 rows)

```

### Q8.4 Weekend admission share by hospital (top 5, min 20 claims)
```
hospital_name                | claims | weekend_pct 
--------------------------------------------+--------+-------------
 Shree Sai Care Hospital, Nashik            |    138 |        64.5
 Lifeline Nursing Home, Gondia              |    120 |        62.5
 Shanti Hospital & Research Centre, Chennai |     54 |        46.3
 Global Nursing Home, Mumbai                |     81 |        45.7
 Sahyadri Medical Centre, Hyderabad         |     45 |        44.4
(5 rows)

```

### Q8.5 Overall weekend share
```
weekend_pct 
-------------
        29.0
(1 row)

```

### Q9.1 Decision time: cashless in hours, reimbursement in days
```
claim_type   | decided | avg_hours | avg_days | cashless_within_3h_pct | reimb_within_30d_pct 
---------------+---------+-----------+----------+------------------------+----------------------
 Reimbursement |    5284 |     396.8 |     16.5 |                    0.0 |                 89.9
 Cashless      |    9638 |       5.0 |      0.2 |                   33.1 |                  0.0
(2 rows)

```

### Q9.2 Time spent in each stage (reimbursement claims)
```
stage        | times | avg_days_in_stage 
--------------------+-------+-------------------
 Query raised       |  1787 |               9.5
 Under review       |  5284 |               8.7
 Documents received |  1787 |               6.3
 Approved           |  4587 |               2.5
 Submitted          |  5462 |               2.4
(5 rows)

```

### Q9.3 Does a document query slow the claim down?
```
path     | claims | avg_days_to_decision 
--------------+--------+----------------------
 No query     |   3497 |                 13.2
 Query raised |   1787 |                 23.1
(2 rows)

```

### Q10.1 View for dashboards
```
CREATE VIEW
 rows_in_view | avg_age 
--------------+---------
        15292 |    41.7
(1 row)

```

### Q10.2 Function
```
CREATE FUNCTION
 silver | gold | platinum 
--------+------+----------
  102.8 | 78.2 |     53.8
(1 row)

```
