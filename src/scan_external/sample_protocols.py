import json
import random
import re
from pathlib import Path

from classify_protocols import NO_SUPPORT, PROTOCOLS_FILE

DATASET_DIR = Path("empirical/dataset")
SAMPLE_LOG = Path("logs/empirical/external/protocol_sample.json")
LABEL_SHEET = Path("results/protocol_precision/label_sheet.json")
SAMPLE_SIZE = 30


def find_locations(address: str, interfaces: list[str]) -> list[str]:
    locations = []
    for file in sorted((DATASET_DIR / address).rglob("*.sol")):
        lines = file.read_text("utf-8", errors="replace").split("\n")
        for number, line in enumerate(lines, 1):
            match = re.match(r"\s*interface\s+(\w+)", line)
            if match and match.group(1) in interfaces:
                locations.append(f"{file.as_posix()}:{number}")
    return locations


if __name__ == "__main__":
    with open(PROTOCOLS_FILE, encoding="utf-8") as f:
        addresses = json.load(f)["addresses"]

    seed = random.randint(0, 2 ** 32 - 1)
    random.seed(seed)

    per_protocol = {}
    sample_list = []
    label_list = []
    for protocol, pattern in NO_SUPPORT.items():
        matched = {}
        for address, item in addresses.items():
            interfaces = []
            for name in item["not_implemented"]:
                if pattern.search(name):
                    interfaces.append(name)
            if interfaces:
                matched[address] = interfaces

        pool = sorted(matched)
        sampled = random.sample(pool, min(SAMPLE_SIZE, len(pool)))
        per_protocol[protocol] = {"matched": len(pool), "sampled": len(sampled)}
        for address in sampled:
            interfaces = matched[address]
            sample_list.append({
                "protocol": protocol,
                "address": address,
                "interfaces": interfaces,
            })
            label_list.append({
                "protocol": protocol,
                "address": address,
                "interfaces": interfaces,
                "locations": find_locations(address, interfaces),
                "correct": None,
                "note": "",
            })

    sample_result = {
        "seed": seed,
        "sample_size": SAMPLE_SIZE,
        "per_protocol": per_protocol,
        "total_sampled": len(sample_list),
        "sample_list": sample_list,
    }

    SAMPLE_LOG.parent.mkdir(parents=True, exist_ok=True)
    with open(SAMPLE_LOG, "w", encoding="utf-8") as f:
        json.dump(sample_result, f, ensure_ascii=False, indent=2)

    LABEL_SHEET.parent.mkdir(parents=True, exist_ok=True)
    with open(LABEL_SHEET, "w", encoding="utf-8") as f:
        json.dump(label_list, f, ensure_ascii=False, indent=2)
