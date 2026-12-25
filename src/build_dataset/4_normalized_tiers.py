import json
import re
import random
from pathlib import Path
from collections import defaultdict
from statistics import quantiles
from collections import Counter

CANDIDATE_POOL = Path("logs/build_dataset/candidate_pool.jsonl")
SOLANG_COMPILE_LOGS = Path("logs/empirical/solang/solang_empirical_dataset.jsonl")
SAMPLE_FILE = Path("logs/build_dataset/sample.json")
RESULT_FILE = Path("logs/build_dataset/normalize.json")

def classify(error_count: int, q1: int, q2: int, q3: int) -> str:
    if error_count <= q1:
        return "L1"
    elif error_count <= q2:
        return "L2"
    elif error_count <= q3:
        return "L3"
    
    return "L4"

def normalize(message: str) -> str:
    message = re.sub(r"'[^']*'", "'<*>'", message)
    return re.sub(r"\d+", "<*>", message)

if __name__ == "__main__":

    # read pool
    candidate_pool_list = []
    with open(CANDIDATE_POOL,  encoding="utf-8") as f:
        for line in f:
            if line.strip():
                candidate_pool_list.append(json.loads(line))

    # read solang compile
    solang_compile_list = []
    with open(SOLANG_COMPILE_LOGS,  encoding="utf-8") as f:
        for line in f:
            if line.strip():
                solang_compile_list.append(json.loads(line))

    raw_map = {}
    normalized_map = {}        
    for item in solang_compile_list:
        address = item["address"].lower()
        errors = item.get("errors", [])
        raw_map[address] = len(set(errors))
        normalized_map[address] = len({normalize(m) for m in errors})

    for item in candidate_pool_list:
        address = item["address"].lower()
        item["raw_error_types"] = raw_map[address]
        item["error_types"] = normalized_map[address]

    o1, o2, o3 = (int(q) for q in quantiles([item["raw_error_types"] for item in candidate_pool_list], n=4))
    q1, q2, q3 = (int(q) for q in quantiles([item["error_types"] for item in candidate_pool_list], n=4))
    old_tiers = {item["address"].lower(): classify(item["raw_error_types"], o1, o2, o3) for item in candidate_pool_list}
    tiers = {item["address"].lower(): classify(item["error_types"], q1, q2, q3) for item in candidate_pool_list}

    with open(SAMPLE_FILE, encoding="utf-8") as f:
        sample_list = json.load(f)["sample_list"]
    sample_changed = [item["address"] for item in sample_list if tiers[item["address"].lower()] != item["tier"]]
    sample_old_mismatch = [item["address"] for item in sample_list if old_tiers[item["address"].lower()] != item["tier"]]

    result = {
        "old_layer": {"L1": f"[1, {o1}]", "L2": f"({o1}, {o2}]", "L3": f"({o2}, {o3}]", "L4": f"({o3}, +)"},
        "old_tier_sizes": dict(Counter(old_tiers.values())),
        "changed_contract_projects": sum(old_tiers[a] != tiers[a] for a in tiers),
        "changed_sample_contract_projects": len(sample_changed),
        "sample_changed": sample_changed,
        "sample_old_mismatch": sample_old_mismatch,
        "layer": {
            "L1": f"[1,{q1}]",
            "L2": f"({q1},{q2}]",
            "L3": f"({q2},{q3}]",
            "L4": f"({q3},+)",
        },
        "tier_sizes": dict(Counter(tiers.values())),
        "tiers": tiers,
    }

    RESULT_FILE.parent.mkdir(parents=True, exist_ok=True)
    with open(RESULT_FILE, "w", encoding="utf-8") as f:
        json.dump(result, f, ensure_ascii=False, indent=2)