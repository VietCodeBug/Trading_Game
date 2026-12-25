"""Mo phong chi tiet kinh te 5 ngay, luat tin moi (4 o, 1 o ho neu la vit). Thu vien chuan.
GD = gia dinh khong co trong tai lieu."""
import random, sys, itertools
from functools import lru_cache
from math import comb
from multiprocessing import Pool

VAL = dict(tham=15, quat=20, ghe=25, tv=30, tulanh=35, giuong=45)
PAIN = dict(tham=1, quat=1, ghe=1, tv=4, tulanh=6, giuong=3)
ITEMS = ["hype","loa","kinh","dep","meo","dai","no","vest","sim","mi","veso","sach"]
RANK = ["no","mi","dai","vest","dep","kinh","meo","loa","veso","hype","sim","sach"]
RANK2 = ["mi","dai","dep","kinh","meo","loa","no","veso","hype","sim","sach","vest"]
OLD = dict(cash=40, food=6, food2=10, rent=(20, 35, 55, 80, 120), flat=True, w1=20, w2=12,
           boxes=10, ppb=2, ppb2=1, bonus=0, win=.9, cap=(9999,)*5, loantag=False, w2nobet=False, w2days=(0,1,2,3,4), hidecut=0, rank=RANK, pledge=False, back=.7, look=3,
           news=(1, 2, 2, 2, 1), hide=.7, hidefee=1.25, hide5=True, vest5=True,  # GD: tron duoc 70%
           casday=99, casp=.45, addwin=.9, caught=0,   # ban dau khong co casino; GD 45% an 1:1 khi bat
           loan=40, loanday=4, loanlate=True, items=True)
@lru_cache(None)
def pick(room, need):
    best = None
    for r in range(1, len(room) + 1):
        for c in itertools.combinations(room, r):
            v = sum(VAL[x] for x in c)
            if v >= need:
                k = (r * 2 + sum(PAIN[x] for x in c) + (v - need) * .1, c)
                if best is None or k < best: best = k
    return best and best[1]

def dist(P, second, h):
    """phan phoi tien mot ca, h = ti le nem dung o"""
    if P["flat"]: return [(P["w2"] if second else P["w1"], 1.0)]
    n = P["boxes"]; k = P["ppb2"] if second else P["ppb"]
    return [(i*k + (P["bonus"] if i == n else 0), comb(n,i)*h**i*(1-h)**(n-i)) for i in range(n+1)]
def avgw(P, h, sec): return sum(w*p for w, p in dist(P, sec, h))
def shift(P, rng, h, sec):
    if P["flat"]: return P["w2"] if sec else P["w1"]
    n = P["boxes"]; ok = sum(rng.random() < h for _ in range(n))
    return ok * (P["ppb2"] if sec else P["ppb"]) + (P["bonus"] if ok == n else 0)

def run(P, rng, S, q0, h=None):
    if h is None: h = rng.uniform(.70, .95)        # GD: tay nghe nem dung o, moi luot mot nguoi
    cash, room, rent = P["cash"], tuple(VAL), list(P["rent"])
    sold = 0; hidden = False; debt = 0; bets = 0; vest = False; bag = set(); mi = 0; ache = 0
    short = []; loan = False; bed = False; nin = False; sure = 0; wa = (avgw(P, h, 0), avgw(P, h, 1))
    def sell(xs):
        nonlocal cash, room, sold, bed
        for x in xs:
            cash += VAL[x]; sold += 1; bed |= x == "giuong"
        room = tuple(x for x in room if x not in xs)
    def lose(x):
        nonlocal room, sold, bed
        room = tuple(y for y in room if y != x); sold += 1; bed |= x == "giuong"
    for d in range(5):
        if mi: mi -= 1
        else: cash -= P["food"] if "tulanh" in room else P["food2"]
        if loan and d + 1 == P["loanday"]:
            if room: lose(max(room, key=VAL.get))
            loan = False
        ns = S["shifts"][d]; nn = P["news"][d]
        if ns == 3: ns = 2 if cash + wa[0] < rent[d] + debt else 1   # ca hai chi khi tam tinh thieu tien toi nay
        if d not in P["w2days"]: ns = min(ns, 1)
        if ns == 2: nn = 0 if P["w2nobet"] else min(nn, 1)
        mult = 1 + .15*("dai" in bag) + .10*("dep" in bag)            # GD
        if ache and d == ache: mult -= .3                              # GD
        left = P["cap"][d]; pl_used = False
        def eye(morning):                                              # GD: he so mat do / mon la
            m = 1 - .15*("tv" not in room) - .05*("ghe" not in room) - .05*("quat" not in room)
            if morning: m -= .20*("giuong" not in room)
            m += .10*("meo" in bag) + .10*("loa" in bag) + .20*("kinh" in bag and morning)
            return min(1, q0*m)
        def amount(found, remw):
            """tien muon cuoc khi khong thay ho / thay ho"""
            c = max(0, cash); k, f = S["bet"]
            if found and S.get("sure", True): s = c
            elif k == "frac": s = c*f
            elif k == "toi": s = max(0, rent[d]+debt-cash-remw - f*sum(VAL[x] for x in room))/P["win"]
            else:
                fut = sum(rent[d:]) + debt + P["food"]*(4-d)
                inc = remw + sum(wa[0] + wa[1]*(S["shifts"][e] == 2 and e in P["w2days"]) for e in range(d+1, 5))
                s = max(0, fut-cash-inc - f*sum(VAL[x] for x in room))/P["win"]
            s = int(min(s, c, left)); return s if s >= 5 else 0
        def news(morning, remw):
            """tra ve tien nhan ve luc vo le; da tru tien cuoc"""
            nonlocal cash, bets, left, pl_used, sure
            if not S["bet"]: return 0
            if d >= 1 and S["sell"] == "all": sell(room)
            elif d >= 1 and S["sell"] == "one" and room: sell((min(room, key=VAL.get),))
            fake = rng.random() < .5; pos = rng.randrange(4); q = eye(morning)
            found = fake and pos < 2 and rng.random() < q
            s = amount(found, remw); op = S.get("open") and morning and not found and q0 > 0 and S["shifts"][d]
            if op and S["open"] == "add": s = min(max(5, s//2), max(5, left//2)) if s else 0
            if not s: return 0
            item = None; a = 0
            if P["pledge"] and not pl_used and room and S.get("pledge") and (not found if P["pledge"] == "that" else found):
                item = max(room, key=VAL.get); pl_used = True
            cash -= s; left -= s; bets += 1; sure += found
            win = True if found else (not fake if q0 > 0 else rng.random() < .5)
            if op:
                cash -= P["look"]
                if fake and pos == 2 and rng.random() < q: return s*P["back"]
                if S["open"] == "add":
                    a = int(max(0, min(s, cash, left))); s += a; cash -= a; left -= a
            if item and not win: lose(item)
            return s*(1+P["win"]) - a*(P["win"]-P["addwin"]) + (VAL[item]*P["win"] if item else 0) if win else 0
        back = news(True, wa[0]*(ns > 0) + wa[1]*(ns > 1)) if nn else 0
        for i in range(ns): cash += shift(P, rng, h, i)*mult
        cash += back
        if nn == 2: cash += news(False, 0)
        if d == 4 and "veso" in bag and rng.random() < .01: cash += 100     # GD
        due = rent[d] + debt; short.append(cash < due); ended = casino = False
        def dodge():
            nonlocal vest, hidden, debt, nin, due
            if d == 4 and not P["hide5"]: pass
            elif not hidden:
                hidden = True
                p = P["hide"]*(1 if "tham" in room else .6)*(.6 if "dep" in bag else 1)
                if rng.random() < p: debt = due*(1-P["hidecut"] if P["hidecut"] else P["hidefee"]); return True
                nin = True; due *= 1+P["caught"]
            if vest and (d < 4 or P["vest5"]): vest = False; debt = due; return True
            return False
        if S["hide"] == d+1: ended = dodge()
        if not ended and cash < due:
            c = pick(room, due-cash)
            if c: sell(c)
            elif S["hide"] and dodge(): ended = True
            elif d+1 >= P["casday"] and S.get("cas"):
                tot = cash + sum(VAL[x] for x in room); x = due - tot
                if x <= tot: sell(room); casino = True; cash += x if rng.random() < P["casp"] else -x
        if not ended:
            if cash < due - 1e-9: return dict(day=d+1, ok=False, sold=sold, cash=cash, bets=bets, bed=bed, nin=nin, owe=0, short=short)
            cash -= due; debt = 0
        if P["items"] and not casino and d < 4:
            off = rng.sample([i for i in ITEMS if i not in bag], 3)
            if (not P["loanlate"] and d+1 >= P["loanday"]) or (P["loantag"] and not room): off = [o for o in off if o != "no"]
            it = min(off, key=P["rank"].index); bag.add(it)
            if it == "no": cash += max(VAL[x] for x in room)+10 if P["loantag"] else P["loan"]; loan = not P["loantag"]
            if it == "no" and P["loantag"]: lose(max(room, key=VAL.get))  # Barry dan tem, khong ban duoc nua
            elif it == "mi": mi = 2; ache = d+1
            elif it == "vest": vest = True; rent = [r*1.1 if i > d else r for i, r in enumerate(rent)]
    return dict(day=5, ok=True, sold=sold, cash=cash, bets=bets, bed=bed, nin=nin, owe=debt, short=short)

def pol(sh, bet=0, sell="no", hide="last", **k): return dict(shifts=tuple(map(int, sh)), bet=bet, sell=sell, hide=hide, **k)
NEV = [("cay 1 ca", pol("11111")), ("cay 21112", pol("21112")), ("cay 2 ca", pol("22222")), ("cay 2 ca, tron dem 4", pol("22222", hide=4)), ("cay 2 ca, tron dem 5", pol("22222", hide=5))]
HUMAN = pol("11111", ("frac", .5), open="add", pledge=False)
def pool():
    out = []
    for sh in ("11111", "11121", "11221", "33333", "22222"):
        for b in (("frac", 0), ("frac", .25), ("frac", .5), ("frac", 1), ("toi", 1), ("ca", 0), ("ca", 1)):
            for se in ("no", "one", "all"):
                for op in (None, "add"):
                    for hd in ("last", 3, 4):
                        out.append((f"{sh} {b[0]}{b[1]} ban={se} mo={op} tron={hd}", pol(sh, b, se, hd, open=op, pledge=True)))
    return out
SK = (0, .4, .7, .95)

def job(a):
    P, S, q, n, seed, h = a; rng = random.Random(seed)
    return sum(run(P, rng, S, q, h)["ok"] for _ in range(n))/n

def ceiling(P, q, h=.825, hide=True):
    """Quy hoach dong toi uu moi quyet dinh; do = tien mat, bo qua mon la, tac hai mat do, cam do, casino."""
    M = 420; R = P["rent"]; w = P["win"]; f = P["food"]
    pf = q/4; pT = .5/(1-pf); ph = (q/8)/(1-pf); pT3 = .5/(1-3*q/8)  # xac suat hau nghiem
    c = lambda x: min(M, int(x))
    def bet(U, lim, buzz, cap):
        o = [0]*(M+1)
        for W in range(M+1):
            m = min(W, lim, cap); st = 1 if m < 40 else 4
            pg = w*35 if P["pledge"] is True and buzz and m >= 5 else 0; bs = bn = U[W]
            for s in list(range(5, m+1, st)) + ([m] if m >= 5 else []):
                bs = max(bs, U[c(W+w*s+pg)])
                bn = max(bn, pT*U[c(W+w*s)] + (1-pT)*U[W-s])
                if buzz and W-s >= 0:
                    L = P["look"]; k = max(0, W-L); a = min(s, max(0, k-s), cap-s)
                    g = max(pT3*U[c(k+w*s+P["addwin"]*x)] + (1-pT3)*U[max(0, k-s-x)] for x in (0, max(0, a)))
                    bn = max(bn, ph*U[max(0, int(k-(1-P["back"])*s))] + (1-ph)*g)
            o[W] = pf*bs + (1-pf)*bn
        return o
    cur = [[1.0]*(M+1)]*3
    for d in range(4, -1, -1):
        new = []
        for x in range(3):                          # 0 con tron, 1 da tron, 2 dang no
            due = int(R[d] + (R[d-1]*(1-P["hidecut"] if P["hidecut"] else P["hidefee"]) if x == 2 and d else 0)); E = []
            for W in range(M+1):
                pay = cur[1 if x else 0][W-due] if W >= due else 0
                if hide and x == 0 and (d < 4 or P["hide5"]):
                    pay = max(pay, P["hide"]*cur[2][W] + (1-P["hide"])*(cur[1][W-int(due*(1+P["caught"]))] if W >= int(due*(1+P["caught"])) else 0))
                E.append(pay)
            opts = []
            for ns in (1, 2):
                if ns == 2 and d not in P["w2days"]: continue
                nn = 1 if ns == 2 else P["news"][d]
                V = bet(E, 999, False, P["cap"][d]//2) if nn == 2 else E
                for sec in range(ns):
                    ds = [t for t in dist(P, sec, h) if t[1] > .003]; z = sum(p for _, p in ds)
                    V = [sum(p*V[c(W+a)] for a, p in ds)/z for W in range(M+1)]
                V0 = V
                V = bet(V, P["cash"] if d == 0 else 999, True, P["cap"][d] if nn == 1 else P["cap"][d]//2)
                if ns == 2 and P["w2nobet"]: V = V0
                opts.append([V[max(0, W-f)] for W in range(M+1)])
            new.append([max(v) for v in zip(*opts)])
        cur = new
    return cur[0][P["cash"] + sum(VAL.values())]

def endings(a):
    P, S, q, n, seed = a; rng = random.Random(seed); e = {}; cs = []; so = []; SH = [[] for _ in range(5)]
    def add(k): e[k] = e.get(k, 0) + 1/n
    for _ in range(n):
        r = run(P, rng, S, q)
        for i, x in enumerate(r["short"]): SH[i].append(x)
        if not r["ok"]: add(f"chet d{r['day']}")
        if not r["ok"]: add("nin tho" if r["nin"] else "bi duoi"); continue
        cs.append(r["cash"]); so.append(r["sold"])
        if r["cash"] >= 120: add("[vi>=120 sau khi tra]")
        for t in (80, 100, 150, 300):
            if r["cash"] > t and r["bed"]: add(f"[giuong ban, vi>{t}]")
        if r["owe"]: add("[qua dem 5 ma chua tra]")
        add("tho be" if not r["bets"] else "dai gia" if r["cash"] > 300 and r["bed"] else
            "nguyen phong" if r["sold"] <= 1 else "phong trong" if r["sold"] >= 5 else "tit chung")
    e["thieu tien toi 1-5"] = "/".join(f"{sum(x)/max(1,len(x)):.0%}" for x in SH)
    cs.sort(); e["vi giua"] = cs[len(cs)//2] if cs else 0; e["vi p95"] = cs[int(len(cs)*.95)] if cs else 0
    e["mon ban"] = sum(so)/max(1, len(so)); return e

def fmt(v): return " ".join(f"{x:6.1%}" for x in v)
def report(P, pl, n, nm, search=600, full=True):
    print(f"\n===== {nm} ===== n={n}, cot: mu / non .4 / kha .7 / gioi .95")
    r = pl.map(job, [(P, s, 0, n, 7+i, None) for i, (_, s) in enumerate(NEV)])
    for (a, _), x in zip(NEV, r): print(f"  {a:26s}{x:6.1%}")
    if not P["flat"]: print("  cay 2 ca, nem dung 70/80/90/95%:", fmt(pl.map(job, [(P, NEV[2][1], 0, n, 5, h) for h in (.7,.8,.9,.95)])))
    print("  HOP LY                    ", fmt(pl.map(job, [(P, HUMAN, q, n, 50, None) for q in SK])))
    if not full: return
    po = pool(); D = dict(po); m = pl.map(job, [(P, s, q, search, 99+i, None) for i, (_, s) in enumerate(po) for q in SK], chunksize=8)
    M = {po[i][0]: m[4*i:4*i+4] for i in range(len(po))}; best = [0]*4; rows = []
    for j, q in enumerate(SK):
        b = max(M, key=lambda k: M[k][j]); v = pl.map(job, [(P, D[b], x, n, 777, None) for x in SK]); rows.append((b, v))
        print(f"  tot nhat o {q}: {b:42s}", fmt(v))
    best = [max(v[j] for _, v in rows) for j in range(4)]
    k, v = min(rows, key=lambda t: max(best[j]-t[1][j] for j in range(4)))
    print(f"  cach co dinh deu tay nhat: {k}, kem toi da {max(best[j]-v[j] for j in range(4)):.1%}")
    print("  trung vi ca bay           ", fmt([sorted(x[j] for x in M.values())[len(M)//2] for j in range(4)]))
    print("  TRAN quy hoach dong       ", fmt(pl.starmap(ceiling, [(P, q) for q in SK])))
    for q, e in zip(SK, pl.map(endings, [(P, HUMAN, q, n, 3) for q in SK])):
        print(f"  ket q={q}:", ", ".join(f"{a} {b}" if isinstance(b, str) else f"{a} {b:.1f}" if a in ("vi giua","vi p95","mon ban") else f"{a} {b:.1%}" for a, b in sorted(e.items())))

NEW = dict(OLD, rent=(25, 45, 70, 95, 125), flat=False, boxes=8, ppb=3, ppb2=2, cap=(40,)*5, addwin=.5, pledge="that", caught=.3, hidefee=1,
           w2nobet=True, w2days=(1, 2, 3), hidecut=0, hide5=False, vest5=False, loanlate=False, loantag=True, loan=50, rank=RANK2)
TEST = [("sau", {}), ("nha dem 3 la 70 (tong 375)", dict(rent=(25,45,70,100,135))), ("tien nha cu 310", dict(rent=OLD["rent"])),
        ("ca hai van duoc cuoc sang", dict(w2nobet=False)), ("ca hai duoc ca 5 ngay", dict(w2days=(0,1,2,3,4))), ("khong cho cam do", dict(pledge=False)),
        ("tran 20/30/40/60/80", dict(cap=(20,30,40,60,80))), ("tran 20", dict(cap=(20,)*5)), ("tran 40", dict(cap=(40,)*5)),
        ("tran 60", dict(cap=(60,)*5)), ("tran 80", dict(cap=(80,)*5)), ("khong tran", dict(cap=(9999,)*5)),
        ("cho tron dem 5", dict(hide5=True, vest5=True)), ("tron 50%", dict(hide=.5)), ("tron 90%", dict(hide=.9)),
        ("tron luat cu +25%", dict(hidefee=1.25)), ("khong mon la", dict(items=False)), ("casino tu dem 3", dict(casday=3))]
GREEDY = pol("11111", ("frac", 1), "all", open="add", pledge=True)
if __name__ == "__main__":
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 20000; part = sys.argv[2] if len(sys.argv) > 2 else "123"
    with Pool() as pl:
        if "1" in part: report(OLD, pl, n, "TRUOC", 400)
        if "2" in part: report(NEW, pl, n, "SAU", 400)
        if "3" in part:
            print("\nDO NHAY: cay 2 ca (tron cuoi / tron dem 4) | hop ly mu/non/kha/gioi | hop ly nhung tron dem 4 | hai ca+gap thep")
            X = pol("22222", ("ca", 1), "one", pledge=True); HC = dict(HUMAN, cas=True); H4 = dict(HUMAN, hide=4)
            for k, v in TEST:
                P = dict(NEW, **v); r = pl.map(job, [(P, pol("22222", hide=x, cas=True), 0, n, 1, None) for x in ("last", 4)] + [(P, s, q, n, 2, None) for s in (HC, H4, X) for q in SK])
                print(f"  {k:28s}", fmt(r[:2]), "|", fmt(r[2:6]), "|", fmt(r[6:10]), "|", fmt(r[10:]))
            for nm, S, q in (("cay 2 ca tron dem 4", pol("22222", hide=4), 0), ("tham gioi, ban het", GREEDY, .95)):
                print("ket,", nm, {a: b if isinstance(b, str) else round(b, 3) for a, b in endings((NEW, S, q, n, 4)).items()})
