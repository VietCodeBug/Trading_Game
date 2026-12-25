"""Tao de thu mu va cham diem cho kho tin (Docs/V2/22).
python blind_test.py make THU_MUC [seed]   -> de.md, dapan.json
python blind_test.py score THU_MUC tra_loi.json"""
import json, random, sys, pathlib
HERE = pathlib.Path(__file__).parent
CHO = {"gio": "Ảnh/giờ", "nguon": "Nguồn", "pham_vi": "Chữ nhỏ", "loi_ich": "Ai đưa tin"}


def make(out, seed=1):
    d = json.loads((HERE / "news_cards.json").read_text(encoding="utf-8"))
    rng, cards = random.Random(seed), []
    for t in d["tin"]:
        lo = [None, None] + rng.sample(list(CHO), 2)  # 2 that, 2 vit moi tit
        cards += [(t, x) for x in lo]
    rng.shuffle(cards)
    md, key = [f"Hôm nay: {d['ngay']} (đọc tin lúc trưa). Luật: {d['luat']}\n"], {}
    for i, (t, lo) in enumerate(cards, 1):
        key[str(i)] = {"tin": t["id"], "ho": lo}
        md.append(f"## {i}. {t['tit']}\n")
        md += [f"- {ten}: {(t['ho'] if k == lo else t['sach'])[k]}" for k, ten in CHO.items()]
        md.append("")
    out.mkdir(parents=True, exist_ok=True)
    (out / "de.md").write_text("\n".join(md), encoding="utf-8")
    (out / "dapan.json").write_text(json.dumps(key), encoding="utf-8")


def score(out, ans):
    key = json.loads((out / "dapan.json").read_text(encoding="utf-8"))
    a = json.loads(pathlib.Path(ans).read_text(encoding="utf-8"))
    sai = [(i, k["tin"], k["ho"] or "that", a.get(i)) for i, k in key.items() if (a.get(i) == "VIT") != bool(k["ho"])]
    print(f"dung {len(key) - len(sai)}/{len(key)}"); [print("  sai", s) for s in sai]


if __name__ == "__main__":
    o = pathlib.Path(sys.argv[2])
    make(o, int(sys.argv[3]) if len(sys.argv) > 3 else 1) if sys.argv[1] == "make" else score(o, sys.argv[3])
