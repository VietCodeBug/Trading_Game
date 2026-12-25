"""Mo phong kinh te luot choi 5 ngay (Docs/V2/19). Chay: python run_economy.py
Khong tinh do dem, chot non, casino va ky nang be hang. Chi dung thu vien chuan."""
import random, sys

CASH = 40
FOOD = 6
WAGE = [0, 20, 32]  # cong mot ngay theo so ca; ca thu hai met nen duoc it hon
WIN, LOSE = 0.9, 1.0
BETS_PER_DAY = 2
RENT = [20, 35, 55, 80, 120]
ROOM = [15, 20, 25, 30, 35, 45]  # gia ban lai: tham, quat, ghe, TV, tu lanh, giuong
MIN_BET = 5


def run(rng, shifts, acc, frac, sell_to_bet=False):
    cash, room, sold = CASH, sorted(ROOM), 0
    for day, rent in enumerate(RENT):
        cash -= FOOD
        bets = 1 if day == 0 else BETS_PER_DAY  # ngay 1 chi co mot tin
        if shifts == 2:
            bets -= 1  # ca thu hai chiem gio cua mot tin
        for _ in range(bets):
            if sell_to_bet and room and day >= 1:
                cash += room.pop(0); sold += 1
            stake = int(max(0, cash) * frac)
            if stake >= MIN_BET:
                cash += stake * WIN if rng.random() < acc else -stake * LOSE
        cash += WAGE[shifts]
        while cash < rent and room:
            need = rent - cash
            pick = next((v for v in room if v >= need), room[-1])
            room.remove(pick); cash += pick; sold += 1
        if cash < rent:
            return day + 1, False, sold, cash
        cash -= rent
    return 5, True, sold, cash


POLICIES = [
    ("Chi lam 1 ca, khong cuoc", 1, .5, 0, False),
    ("Lam 2 ca, khong cuoc", 2, .5, 0, False),
    ("1 ca, cuoc 1/4 vi, doan bua", 1, .5, .25, False),
    ("1 ca, cuoc 1/2 vi, doan bua", 1, .5, .5, False),
    ("1 ca, cuoc 1/2 vi, doc dung 65%", 1, .65, .5, False),
    ("1 ca, cuoc 1/2 vi, doc dung 75%", 1, .75, .5, False),
    ("1 ca, cuoc 1/2 vi, doc dung 85%", 1, .85, .5, False),
    ("1 ca, ban do de cuoc 1/2, dung 75%", 1, .75, .5, True),
    ("1 ca, ban do tat tay, dung 75%", 1, .75, 1, True),
    ("1 ca, ban do tat tay, doan bua", 1, .5, 1, True),
    ("2 ca, cuoc 1/2 vi, doc dung 65%", 2, .65, .5, False),
    ("Khong lam, cuoc 1/2 vi, doc dung 75%", 0, .75, .5, False),
]

if __name__ == "__main__":
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 100_000
    print(f"tong tien nha {sum(RENT)}, do trong phong {sum(ROOM)}, n={n}")
    for i, (name, s, a, f, b) in enumerate(POLICIES):
        rng = random.Random(1000 + i)
        r = [run(rng, s, a, f, b) for _ in range(n)]
        wins = [x for x in r if x[1]]
        die = [sum(1 for x in r if not x[1] and x[0] == d) / n for d in range(1, 6)]
        med = sorted(x[3] for x in wins)[len(wins) // 2] if wins else 0
        sold = sum(x[2] for x in wins) / len(wins) if wins else 0
        print(f"{name:38s} song {len(wins)/n:6.1%} | vi con {med:5.0f} | mon da ban {sold:3.1f} | bi duoi ngay 1-5: "
              + " ".join(f"{d:4.0%}" for d in die))
