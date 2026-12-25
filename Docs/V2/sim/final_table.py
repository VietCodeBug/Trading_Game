"""Bang so trong tai lieu 19, muc 9. Chay: python sim/final_table.py"""
import random
import run_economy as R
N = 8000


def f(S, q, h=None):
    g = random.Random(9)
    return sum(R.run(R.NEW, g, S, q, h)["ok"] for _ in range(N)) / N


if __name__ == "__main__":
    for ten, S in (("cuoc nua vi", R.HUMAN),
                   ("chi cuoc phan thieu", R.pol("11111", ("ca", 1), open="add", pledge=True)),
                   ("ban het de tat tay", R.pol("11111", ("frac", 1), "all", open="add", pledge=True)),
                   ("hai ca + cuoc phan thieu", R.pol("22222", ("toi", 1), "one", pledge=True))):
        print(f"{ten:26s}", *(f"{f(S, q):5.0%}" for q in (0, .4, .7, .95)))
    W = R.pol("22222")
    print("hai ca, khong cuoc", f"{f(W, 0):.0%}", "| nem dung 90/95/100%:", *(f"{f(W, 0, h):.0%}" for h in (.9, .95, 1.0)))
