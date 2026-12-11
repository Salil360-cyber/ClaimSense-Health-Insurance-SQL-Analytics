"""ClaimSense: synthetic health-insurance dataset (BFSI + healthcare). Seeded."""
import numpy as np, pandas as pd, datetime as dt, random, os
rng = np.random.default_rng(2026); random.seed(2026)
OUT = "data"; os.makedirs(OUT, exist_ok=True)
END = pd.Timestamp("2025-12-31")

# ---------- cities ----------
cities = [("Mumbai","Maharashtra","Tier 1",14),("Pune","Maharashtra","Tier 1",9),("Delhi","Delhi","Tier 1",13),
          ("Bengaluru","Karnataka","Tier 1",12),("Hyderabad","Telangana","Tier 1",9),("Chennai","Tamil Nadu","Tier 1",8),
          ("Nagpur","Maharashtra","Tier 2",6),("Jaipur","Rajasthan","Tier 2",6),("Indore","Madhya Pradesh","Tier 2",5),
          ("Lucknow","Uttar Pradesh","Tier 2",6),("Nashik","Maharashtra","Tier 3",4),("Gondia","Maharashtra","Tier 3",3),
          ("Bhopal","Madhya Pradesh","Tier 2",5)]
C = pd.DataFrame(cities, columns=["city","state","tier","w"]); cw = C.w / C.w.sum()

# ---------- hospitals ----------
hosp_words = ["City","Care","Life","Sunrise","Apollo Star","Sanjeevani","Lotus","Medicity","Shanti","Global","Arogya","Hope","Unity","Wellness","Metro","Sahyadri","Galaxy","Prime","Om","Seva"]
hrows = []; hid = 1
for c in C.itertuples():
    n = {"Tier 1": 28, "Tier 2": 18, "Tier 3": 10}[c.tier]
    for i in range(n):
        name = f"{random.choice(hosp_words)} {random.choice(['Hospital','Multispecialty Hospital','Nursing Home','Medical Centre','Hospital & Research Centre'])}"
        htype = "Multi-specialty" if ("Multi" in name or "Research" in name or "Medicity" in name or rng.random() < 0.4) else "General"
        hrows.append(dict(hospital_id=f"H{hid:04d}", hospital_name=f"{name}, {c.city}", city=c.city, state=c.state,
                          hospital_type=htype, is_network=bool(rng.random() < 0.72), beds=int(rng.integers(30, 400) if htype == "Multi-specialty" else rng.integers(15, 120)),
                          cost_factor=round(float({"Tier 1": 1.25, "Tier 2": 1.0, "Tier 3": 0.82}[c.tier] * rng.uniform(0.85, 1.15)), 3)))
        hid += 1
H = pd.DataFrame(hrows)
# two planted outlier hospitals
for nm, city in [("Shree Sai Care Hospital", "Nashik"), ("Lifeline Nursing Home", "Gondia")]:
    H.loc[len(H)] = dict(hospital_id=f"H{hid:04d}", hospital_name=f"{nm}, {city}", city=city, state="Maharashtra",
                         hospital_type="General", is_network=True, beds=40, cost_factor=1.0); hid += 1
OUTLIERS = H.hospital_id.iloc[-2:].tolist()

# ---------- diagnoses ----------
D = pd.DataFrame([
 ("D01","Dengue fever","Infectious",3,45000),("D02","Typhoid","Infectious",4,38000),("D03","Malaria","Infectious",3,30000),
 ("D04","Pneumonia","Respiratory",5,70000),("D05","Asthma attack","Respiratory",2,25000),("D06","COVID-19","Respiratory",6,90000),
 ("D07","Heart attack (angioplasty)","Cardiac",5,260000),("D08","Bypass surgery","Cardiac",9,420000),("D09","Heart rhythm disorder","Cardiac",3,85000),
 ("D10","Knee replacement","Orthopaedic",5,280000),("D11","Fracture surgery","Orthopaedic",4,120000),("D12","Spine surgery","Orthopaedic",6,300000),
 ("D13","Normal delivery","Maternity",3,45000),("D14","C-section delivery","Maternity",4,85000),
 ("D15","Kidney stones","Renal",2,60000),("D16","Dialysis (cycle)","Renal",1,30000),
 ("D17","Cataract surgery","Eye",1,40000),("D18","Appendix removal","General surgery",3,75000),("D19","Gall bladder removal","General surgery",3,90000),
 ("D20","Hernia repair","General surgery",2,70000),("D21","Chemotherapy (cycle)","Cancer",2,150000),("D22","Cancer surgery","Cancer",8,450000),
 ("D23","Diabetes complications","Metabolic",4,65000),("D24","Gastroenteritis","Infectious",2,28000),("D25","Stroke","Neuro",8,320000),
], columns=["diag_code","diagnosis","category","avg_los_days","base_cost_inr"])

# ---------- members ----------
N = 60000
ci = rng.choice(len(C), N, p=cw)
first_m = ["Aarav","Vivaan","Aditya","Rohan","Ishaan","Kabir","Arjun","Sai","Rahul","Amit","Sanjay","Vikram","Nikhil","Suresh","Ramesh","Prakash"]
first_f = ["Priya","Ananya","Diya","Sneha","Pooja","Kavya","Neha","Riya","Meera","Isha","Tanvi","Shreya","Sunita","Lata","Asha","Rekha"]
last = ["Sharma","Patil","Iyer","Gupta","Deshmukh","Reddy","Khan","Joshi","Nair","Singh","Kulkarni","Mehta","Das","Rao","Verma","Pawar","Shah","Bose","Yadav","Chopra"]
gender = rng.choice(["M","F"], N, p=[0.52, 0.48])
age = np.clip(rng.normal(39, 13, N), 18, 75).astype(int)
join = pd.to_datetime("2024-01-01") + pd.to_timedelta(rng.integers(0, 547, N), unit="D")   # to 2025-06-30
dob = join - pd.to_timedelta(age * 365 + rng.integers(0, 365, N), unit="D")
channel = rng.choice(["Agent","Bancassurance","Online"], N, p=[0.45, 0.30, 0.25])
LATE = rng.random(N) < 0.15
M = pd.DataFrame(dict(member_id=[f"M{100001+i}" for i in range(N)],
    full_name=[f"{random.choice(first_m if g=='M' else first_f)} {random.choice(last)}" for g in gender],
    gender=gender, date_of_birth=dob.date, city=C.city.values[ci], state=C.state.values[ci], city_tier=C.tier.values[ci],
    join_date=join.date, sales_channel=channel))

# ---------- policies ----------
plans = {"Silver": (300000, 12000), "Gold": (500000, 18500), "Platinum": (1000000, 30000)}
pl = rng.choice(list(plans), N, p=[0.45, 0.38, 0.17])
def premium(plan, a):
    base = plans[plan][1]; f = 1.0 if a < 30 else 1.3 if a < 45 else 1.8 if a < 60 else 2.6
    return int(round(base * f * rng.uniform(0.95, 1.05), -1))
P = []; pid = 1
for i in range(N):
    start = pd.Timestamp(join[i]); a = age[i]; plan = pl[i]
    while start <= END:
        end = start + pd.DateOffset(years=1) - pd.Timedelta(days=1)
        prem = premium(plan, a)
        cancelled = rng.random() < 0.03
        pol = dict(policy_id=f"P{pid:06d}", member_id=M.member_id[i], plan=plan, sum_insured=plans[plan][0],
                   annual_premium=prem, start_date=start.date(), end_date=end.date(), status=None, cancel_date=None)
        pid += 1
        if cancelled:
            cd = start + pd.Timedelta(days=int(rng.integers(30, 330)))
            if cd <= END:
                pol["status"] = "Cancelled"; pol["cancel_date"] = cd.date(); P.append(pol); break
        if end >= END:
            pol["status"] = "Active"; P.append(pol); break
        renew_p = {"Agent": 0.78, "Bancassurance": 0.74, "Online": 0.62}[channel[i]]
        if rng.random() < renew_p * (0.62 if LATE[i] else 1.0):
            pol["status"] = "Renewed"; P.append(pol); start = end + pd.Timedelta(days=1); a += 1
        else:
            pol["status"] = "Lapsed"; P.append(pol); break
P = pd.DataFrame(P)
late_by_member = dict(zip(M.member_id, LATE))

# ---------- premium payments (quarterly instalments) ----------
pay = []; payid = 1
for p in P.itertuples():
    q = round(p.annual_premium / 4)
    stop = pd.Timestamp(p.cancel_date) if p.cancel_date else pd.Timestamp(p.end_date)
    for k in range(4):
        due = pd.Timestamp(p.start_date) + pd.DateOffset(months=3 * k)
        if due > END or due > stop: break
        r = rng.random()
        if late_by_member[p.member_id]: r = 0.62 + r * 0.38
        if r < 0.80: delay = int(rng.integers(-5, 6))
        elif r < 0.93: delay = int(rng.integers(6, 31))
        elif r < 0.985: delay = int(rng.integers(31, 75))
        else: delay = None
        paid = (due + pd.Timedelta(days=delay)) if delay is not None else None
        if paid is not None and paid > END: paid = None
        mode = rng.choice(["UPI","Auto-debit","Net banking","Card","Cheque"], p=[0.38, 0.30, 0.15, 0.12, 0.05])
        pay.append(dict(payment_id=f"PAY{payid:07d}", policy_id=p.policy_id, instalment_no=k + 1, due_date=due.date(),
                        amount_due=q, paid_date=paid.date() if paid is not None else None,
                        amount_paid=q if paid is not None else None, payment_mode=mode if paid is not None else None))
        payid += 1
PAY = pd.DataFrame(pay); PAY["amount_paid"] = PAY.amount_paid.astype("Int64")

# ---------- claims ----------
Pm = P.merge(M[["member_id","city","date_of_birth"]], on="member_id")
cat_w_by_age = lambda a: {"Infectious": 0.24, "Respiratory": 0.12, "Cardiac": 0.04 + 0.004 * max(0, a - 35), "Orthopaedic": 0.08 + 0.002 * max(0, a - 40),
    "Maternity": 0.12 if 22 <= a <= 38 else 0.0, "Renal": 0.06, "Eye": 0.02 + 0.004 * max(0, a - 50), "General surgery": 0.12,
    "Cancer": 0.01 + 0.0015 * max(0, a - 40), "Metabolic": 0.03 + 0.002 * max(0, a - 40), "Neuro": 0.005 + 0.001 * max(0, a - 50)}
hosp_by_city = {c: H[H.city == c] for c in C.city}
claims = []; cid = 1
def add_claim(p, adm, hospital=None, diag=None, force_status=None):
    global cid
    a = int((adm - pd.Timestamp(p.date_of_birth)).days / 365.25)
    if diag is None:
        w = cat_w_by_age(a); cats = list(w); pw = np.array([w[k] for k in cats]); pw /= pw.sum()
        cat = rng.choice(cats, p=pw); dsub = D[D.category == cat]; drow = dsub.iloc[int(rng.integers(len(dsub)))]
    else:
        drow = D[D.diag_code == diag].iloc[0]
    if hospital is None:
        if p.city in ("Nashik", "Gondia") and rng.random() < 0.22:
            hrow = H[(H.city == p.city) & (H.hospital_id.isin(OUTLIERS))].iloc[0]
        else:
            hs = hosp_by_city[p.city] if rng.random() < 0.85 else H
            hs = hs[~hs.hospital_id.isin(OUTLIERS)]
            hrow = hs.iloc[int(rng.integers(len(hs)))]
    else:
        hrow = H[H.hospital_id == hospital].iloc[0]
    los = max(1, int(round(rng.normal(drow.avg_los_days, max(1, drow.avg_los_days * 0.35)))))
    cf = hrow.cost_factor * (1.9 if hrow.hospital_id in OUTLIERS else 1.0)
    claimed = int(round(drow.base_cost_inr * cf * rng.lognormal(0, 0.25) * (0.8 + 0.06 * los), -2))
    cashless = bool(hrow.is_network and rng.random() < 0.85)
    disch = adm + pd.Timedelta(days=los)
    sub = disch + pd.Timedelta(hours=int(rng.integers(2, 48))) if cashless else disch + pd.Timedelta(days=int(rng.integers(2, 25)))
    days_since_start = (adm - pd.Timestamp(p.start_date)).days
    r = rng.random()
    if force_status: status = force_status
    elif days_since_start < 30 and drow.category not in ("Infectious",) and r < 0.75: status = "Rejected"
    elif r < 0.08: status = "Rejected"
    elif r < 0.20: status = "Partially approved"
    else: status = "Approved"
    reason = None
    if status == "Rejected":
        reason = "Waiting period" if days_since_start < 30 else rng.choice(["Not covered","Non-disclosure of illness","Documents missing","Policy not active"], p=[0.35, 0.25, 0.3, 0.1])
    cap = p.sum_insured
    appr = 0 if status == "Rejected" else (min(claimed, cap) if status == "Approved" else int(round(min(claimed, cap) * rng.uniform(0.55, 0.9), -2)))
    # decision time
    hq = False
    if cashless: dec = sub + pd.Timedelta(hours=float(rng.gamma(2.0, 2.5)))
    else:
        dd = rng.gamma(3.0, 4.5); hq = rng.random() < 0.35
        if hq: dd += rng.gamma(2.0, 5.0)
        dec = sub + pd.Timedelta(days=float(dd))
    pend = dec > END + pd.Timedelta(days=1) or sub > END
    claims.append(dict(claim_id=f"C{cid:06d}", policy_id=p.policy_id, member_id=p.member_id, hospital_id=hrow.hospital_id,
                       diag_code=drow.diag_code, admission_date=adm.date(), discharge_date=disch.date(), claim_type="Cashless" if cashless else "Reimbursement",
                       claimed_amount=claimed, approved_amount=None if pend else appr, claim_status="Pending" if pend else status,
                       rejection_reason=None if pend else reason, submitted_at=sub, decided_at=None if pend else dec,
                       has_query=(not cashless) and hq))
    cid += 1

for p in Pm.itertuples():
    pstart = pd.Timestamp(p.start_date); pend_ = min(pd.Timestamp(p.cancel_date) if p.cancel_date else pd.Timestamp(p.end_date), END)
    span = (pend_ - pstart).days
    if span <= 0: continue
    a = int((pstart - pd.Timestamp(p.date_of_birth)).days / 365.25)
    lam = (0.19 + 0.005 * max(0, a - 35)) * span / 365
    for _ in range(rng.poisson(lam)):
        adm = pstart + pd.Timedelta(days=int(rng.integers(0, span)))
        if adm + pd.Timedelta(days=10) > END and rng.random() < 0.3: continue
        add_claim(p, adm)
# planted: repeat claimers (40 members, 3 claims within 60 days)
for p in Pm.sample(40, random_state=5).itertuples():
    pstart = pd.Timestamp(p.start_date); pend_ = min(pd.Timestamp(p.cancel_date) if p.cancel_date else pd.Timestamp(p.end_date), END)
    if (pend_ - pstart).days < 90: continue
    base = pstart + pd.Timedelta(days=int(rng.integers(30, (pend_ - pstart).days - 60)))
    for k in range(3): add_claim(p, base + pd.Timedelta(days=int(k * rng.integers(12, 25))))
CL = pd.DataFrame(claims).sort_values(["admission_date","claim_id"]).reset_index(drop=True)
# planted: early claims approved by mistake (control gap)
early = CL[(CL.claim_status == "Rejected") & (CL.rejection_reason == "Waiting period")].sample(60, random_state=3).index
CL.loc[early, "claim_status"] = "Approved"; CL.loc[early, "rejection_reason"] = None
CL.loc[early, "approved_amount"] = CL.loc[early, "claimed_amount"]
# planted: weekend admissions at outlier hospitals
mask = CL.hospital_id.isin(OUTLIERS)
for i in CL[mask].index:
    if rng.random() < 0.6:
        d = pd.Timestamp(CL.at[i, "admission_date"]); shift = (5 - d.weekday()) % 7
        nd = d + pd.Timedelta(days=int(shift)); los = (pd.Timestamp(CL.at[i, "discharge_date"]) - d).days
        if nd + pd.Timedelta(days=los + 30) < END:
            CL.at[i, "admission_date"] = nd.date(); CL.at[i, "discharge_date"] = (nd + pd.Timedelta(days=los)).date()
            sub = nd + pd.Timedelta(days=los, hours=10); CL.at[i, "submitted_at"] = sub
            if CL.at[i, "decided_at"] is not None and not pd.isna(CL.at[i, "decided_at"]): CL.at[i, "decided_at"] = sub + pd.Timedelta(hours=5)

# ---------- status log ----------
LOG = []
for c in CL.itertuples():
    sub = pd.Timestamp(c.submitted_at); LOG.append((c.claim_id, "Submitted", sub))
    if c.claim_status == "Pending":
        if rng.random() < 0.6: LOG.append((c.claim_id, "Under review", sub + pd.Timedelta(hours=float(rng.uniform(0.2, 6)))))
        continue
    dec = pd.Timestamp(c.decided_at); span = (dec - sub)
    t1 = sub + span * float(rng.uniform(0.05, 0.25)); LOG.append((c.claim_id, "Under review", t1))
    if c.has_query:
        t2 = t1 + (dec - t1) * float(rng.uniform(0.1, 0.3)); t3 = t2 + (dec - t2) * float(rng.uniform(0.4, 0.8))
        LOG.append((c.claim_id, "Query raised", t2)); LOG.append((c.claim_id, "Documents received", t3))
    LOG.append((c.claim_id, "Rejected" if c.claim_status == "Rejected" else "Approved", dec))
    if c.claim_status != "Rejected":
        paid = dec + pd.Timedelta(hours=float(rng.uniform(2, 120)))
        if paid <= END + pd.Timedelta(hours=23): LOG.append((c.claim_id, "Paid", paid))
LG = pd.DataFrame(LOG, columns=["claim_id","status","changed_at"])
LG["changed_at"] = pd.to_datetime(LG.changed_at).dt.floor("min")
LG.insert(0, "log_id", range(1, len(LG) + 1))
CL["submitted_at"] = pd.to_datetime(CL.submitted_at).dt.floor("min")
CL["decided_at"] = pd.to_datetime(CL.decided_at).dt.floor("min")

CL = CL.drop(columns=["has_query"])
# ---------- split: December 2025 claims become a messy raw feed ----------
dec_mask = pd.to_datetime(CL.admission_date) >= "2025-12-01"
DEC = CL[dec_mask].copy(); CLEAN = CL[~dec_mask].copy()
raw = DEC.copy()
def mdate(d):
    r = rng.random(); d = pd.Timestamp(d)
    return d.strftime("%d-%m-%Y") if r < 0.4 else d.strftime("%Y/%m/%d") if r < 0.6 else d.strftime("%Y-%m-%d")
def inr(x):
    s = f"{int(x):,}"
    # Indian grouping
    n = str(int(x));
    if len(n) > 3: head, tail = n[:-3], n[-3:]; parts = []
    else: return ("₹" if rng.random() < 0.5 else "") + n
    while len(head) > 2: parts.insert(0, head[-2:]); head = head[:-2]
    if head: parts.insert(0, head)
    v = ",".join(parts) + "," + tail
    return ("₹" if rng.random() < 0.5 else "") + (v if rng.random() < 0.7 else n)
raw["admission_date"] = raw.admission_date.map(mdate); raw["discharge_date"] = raw.discharge_date.map(mdate)
raw["claimed_amount"] = raw.claimed_amount.map(inr)
raw["approved_amount"] = [("" if pd.isna(v) else inr(v)) for v in raw.approved_amount]
raw["hospital_id"] = [(" " + h.lower() + " ") if rng.random() < 0.15 else h for h in raw.hospital_id]
raw["diag_code"] = [d.lower() if rng.random() < 0.15 else d for d in raw.diag_code]
raw["claim_type"] = [rng.choice([t, t.upper(), t.lower(), " " + t]) if rng.random() < 0.3 else t for t in raw.claim_type]
raw["claim_status"] = [rng.choice([s.upper(), s.lower(), s + " "]) if rng.random() < 0.3 else s for s in raw.claim_status]
raw = pd.concat([raw, raw.sample(45, random_state=9)]).sample(frac=1, random_state=4).reset_index(drop=True)
raw["submitted_at"] = raw.submitted_at.dt.strftime("%Y-%m-%d %H:%M")
raw["decided_at"] = raw.decided_at.dt.strftime("%Y-%m-%d %H:%M").fillna("")
raw = raw.rename(columns={"claim_id":"claim_id"})

# ---------- write CSVs ----------
M.to_csv(f"{OUT}/members.csv", index=False)
P.to_csv(f"{OUT}/policies.csv", index=False)
PAY.to_csv(f"{OUT}/premium_payments.csv", index=False)
H.drop(columns=["cost_factor"]).to_csv(f"{OUT}/hospitals.csv", index=False)
D.drop(columns=["base_cost_inr"]).to_csv(f"{OUT}/diagnoses.csv", index=False)
CLEAN["approved_amount"] = CLEAN.approved_amount.astype("Int64")
CLEAN.to_csv(f"{OUT}/claims.csv", index=False, date_format="%Y-%m-%d %H:%M")
raw.to_csv(f"{OUT}/claims_raw_dec2025.csv", index=False, encoding="utf-8")
LG.to_csv(f"{OUT}/claim_status_log.csv", index=False, date_format="%Y-%m-%d %H:%M")
print({k: len(v) for k, v in dict(members=M, policies=P, payments=PAY, hospitals=H, diagnoses=D, claims=CLEAN, raw=raw, log=LG).items()})
print("outliers", OUTLIERS, "dec claims", len(DEC))
