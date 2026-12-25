"""So sanh cac cach dung cu rung (luat hien tai trong run_economy.NEW)."""
import random
import run_economy as R
N = 8000
print("ti le song: mu / non .4 / kha .7 / gioi .95")
for aw in (.9, .5):
    P = dict(R.NEW, addwin=aw)
    for name, op in (("khong mo", None), ("mo, giu hoac rut", "look"), ("cuoc nua, mo roi cuoc them", "add")):
        S = R.pol("11111", ("frac", .5), open=op, pledge=False); out = []
        for q in (0, .4, .7, .95):
            rng = random.Random(5); out.append(sum(R.run(P, rng, S, q)["ok"] for _ in range(N))/N)
        print(f"cuoc them an {aw}: {name:28s}", " ".join(f"{x:5.0%}" for x in out))
