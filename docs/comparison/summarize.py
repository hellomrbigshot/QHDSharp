"""Summarize cumulative Metal GPU time from the bundled offscreen replay."""

import argparse
import csv
from itertools import product
from pathlib import Path
from statistics import mean


VARIANTS = ("off", "legacy", "adaptive")
REPETITIONS = (1, 2, 3)
SCENES = ("idle", "scroll", "post_scroll", "drag", "post_drag")
FIELDS = ["variant", "repetition", "scene", "gpu_ns", "active_frames"]


def read_data(path):
    missing = set(product(VARIANTS, REPETITIONS, SCENES))
    data = {}
    with path.open(encoding="utf-8", newline="") as stream:
        rows = csv.reader(stream)
        if next(rows, None) != FIELDS:
            raise ValueError("Unexpected CSV header")
        for line, row in enumerate(rows, 2):
            if len(row) != len(FIELDS) or not all(row[i].isdecimal() for i in (1, 3, 4)):
                raise ValueError(f"Invalid fields on line {line}")
            variant, repetition, scene, gpu_ns, active = row
            key = variant, int(repetition), scene
            if key not in missing:
                raise ValueError(f"Unexpected or duplicate record on line {line}: {key}")
            missing.remove(key)
            # Each 120-tick scene used the same synthetic motion schedule.
            expected = {"off": 0, "legacy": 120,
                        "adaptive": (120, 9, 61, 9, 61)[SCENES.index(scene)]}
            if int(gpu_ns) <= 0 or int(active) != expected[variant]:
                raise ValueError(f"Invalid GPU time or active count on line {line}")
            data[key] = int(gpu_ns)
    if missing:
        raise ValueError(f"Missing records: {sorted(missing)}")
    return data


def main(path):
    data = read_data(path)

    def times(variant, scenes):
        # Sum unrounded nanoseconds within each repetition before converting.
        return [sum(data[variant, rep, s] for s in scenes) / 1_000_000
                for rep in REPETITIONS]

    print("Offscreen replay, mean cumulative GPU time in ms (3 repetitions)")
    print(f"{'Scene':<20}" + "".join(f"{v:>12}" for v in VARIANTS))
    groups = [(s, (s,)) for s in SCENES]
    groups.append(("Full replay", SCENES))
    groups.append(("Both rests (subset)", ("post_scroll", "post_drag")))
    for label, scenes in groups:
        print(f"{label:<20}" + "".join(f"{mean(times(v, scenes)):12.2f}" for v in VARIANTS))

    print("\nFull replay ranges in ms (600 logical frames per repetition)")
    totals = {v: times(v, SCENES) for v in VARIANTS}
    for variant, values in totals.items():
        print(f"{variant:<10} {min(values):.2f} to {max(values):.2f}")
    for baseline in ("off", "legacy"):
        change = mean(totals["adaptive"]) / mean(totals[baseline]) - 1
        print(f"Adaptive vs {baseline}: {change:+.2%} cumulative GPU time")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv", nargs="?", type=Path, default=Path(__file__).with_name("gpu.csv"))
    args = parser.parse_args()
    try:
        main(args.csv)
    except (ValueError, OSError, csv.Error) as error:
        raise SystemExit(f"Cannot summarize {args.csv}: {error}") from error
