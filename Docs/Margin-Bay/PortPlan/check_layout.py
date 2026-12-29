"""Check the proposed XZ drawing only. Requires Python 3 and Shapely 2."""
import json
import math
from pathlib import Path

from shapely import affinity
from shapely.geometry import LineString, Polygon, box


def footprint(spec):
    x, z, w, d, angle = spec
    return affinity.rotate(box(x - w / 2, z - d / 2, x + w / 2, z + d / 2), angle)


def sample(path, step=0.22):
    """Interpolate each segment without duplicating vertices of a closed path."""
    for p, q in zip(path, path[1:]):
        count = math.ceil(math.dist(p, q) / step)
        for i in range(count):
            yield tuple(a + (b - a) * i / count for a, b in zip(p, q))


def check():
    plan = json.loads(Path(__file__).with_name("layout.json").read_text(encoding="utf-8"))
    outlines = {k: Polygon(p) for k, p in plan["outlines"].items()}
    for key, shape in outlines.items():
        assert shape.is_valid and abs(shape.area - plan["areas_m2"][key]) < 0.01, key
    for part in ("PortPeninsula", "C1"):
        assert outlines["C"].buffer(1e-6).covers(outlines[part]), part

    rings = plan["roads"]["asphalt"]
    road = Polygon(rings[0], rings[1:])
    assert road.is_valid and not road.is_empty
    assert outlines["C"].covers(road.intersection(box(60.5, -46, 164, 38)))
    for name, section in plan["roads"]["sections"].items():
        assert road.covers(LineString(section)), name
    for spec in [*plan["plots_x_z_width_depth_deg"].values(), *plan["crates_x_z_width_depth_deg"]]:
        site = footprint(spec)
        assert outlines["C"].covers(site) and road.disjoint(site), spec
    for name in ("loop", "yard", "cafe", "promenade", "west_lane"):
        assert LineString(plan["paths"][name]).distance(road) >= 1.5, name

    drive = plan["roads"]["test_drive"]
    assert drive[0] == drive[-1]
    pts = list(sample(drive))
    gap = math.inf
    # Conservative maximum dimensions from BayShuttle and VanDelivery.
    for i, (x, z) in enumerate(pts):
        prev, nxt = pts[i - 1], pts[(i + 1) % len(pts)]
        yaw = math.degrees(math.atan2(nxt[1] - prev[1], nxt[0] - prev[0]))
        vehicle = footprint((x, z, 5.15, 2.15, yaw))
        assert road.covers(vehicle), (i, x, z)
        gap = min(gap, road.boundary.distance(vehicle))
    print(f"Closed loop {LineString(drive).length:.2f} m | {len(pts)} samples | min. margin {gap:.3f} m")


if __name__ == "__main__":
    check()
