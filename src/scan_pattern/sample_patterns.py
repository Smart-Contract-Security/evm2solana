import json
import random
import sys
from pathlib import Path

HERE = Path(__file__).resolve()
sys.path.insert(0, str(HERE.parents[1]))

from scan_pattern.detectors import _pid_key, pattern_class

DATASET_DIR = Path("empirical/dataset")
SCAN_DIR = Path("logs/empirical/scan")
RESULT_PARTS = 3
SAMPLE_LOG = SCAN_DIR / "pattern_sample.json"
LABEL_FILE = Path("results/pattern_precision/labels.json")
SAMPLE_SIZE = 10

if __name__ == "__main__":
    by_pattern: dict[str, dict[str, list[dict]]] = {}
    for i in range(1, RESULT_PARTS + 1):
        with open(SCAN_DIR / f"scan_patterns_{i}.json", encoding="utf-8") as f:
            part = json.load(f)
        for project in part["per_contract_project"]:
            address = project["address"]
            for hit in project.get("hits", []):
                pid = str(hit["pattern_id"])
                if pid not in by_pattern:
                    by_pattern[pid] = {}
                if address not in by_pattern[pid]:
                    by_pattern[pid][address] = []
                by_pattern[pid][address].append({
                    "address": address,
                    "file": hit["file"],
                    "line": hit["line"],
                    "src": hit["src"],
                    "code_snippet": hit["code_snippet"],
                })
    
    seed = random.randint(0, 2 ** 32 - 1)
    random.seed(seed)

    per_pattern = {}
    sample_list = []
    label_list = []
    for pid in sorted(by_pattern, key=_pid_key):
        by_project = by_pattern[pid]
        project_pool = sorted(by_project)
        all_hits = []
        for address in project_pool:
            hits = sorted(by_project[address], key=lambda h: (h["file"], h["line"], h["src"]))
            by_project[address] = hits
            all_hits.extend(hits)

        if len(project_pool) >= SAMPLE_SIZE:
            chosen_projects = random.sample(project_pool, SAMPLE_SIZE)
            sampled = []
            for address in chosen_projects:
                sampled.append(random.choice(by_project[address]))
        else:
            sampled = random.sample(all_hits, min(SAMPLE_SIZE, len(all_hits)))

        per_pattern[pid] = {
            "matched_occurrences": len(all_hits),
            "matched_projects": len(project_pool),
            "sampled": len(sampled),
        }
        cls = pattern_class(pid)
        for hit in sampled:
            sample_list.append({
                "pattern_id": pid,
                "class": cls,
                "address": hit["address"],
                "file": hit["file"],
                "line": hit["line"],
                "src": hit["src"],
                "code_snippet": hit["code_snippet"],
            })
            location = f"{(DATASET_DIR / hit['address'] / hit['file']).as_posix()}:{hit['line']}"
            label_list.append({
                "pattern_id": pid,
                "class": cls,
                "address": hit["address"],
                "location": location,
                "code_snippet": hit["code_snippet"],
                "correct": None,
            })

    sample_result = {
        "seed": seed,
        "sample_size": SAMPLE_SIZE,
        "per_pattern": per_pattern,
        "total_sampled": len(sample_list),
        "sample_list": sample_list,
    }

    SAMPLE_LOG.parent.mkdir(parents=True, exist_ok=True)
    with open(SAMPLE_LOG, "w", encoding="utf-8") as f:
        json.dump(sample_result, f, ensure_ascii=False, indent=2)

    LABEL_FILE.parent.mkdir(parents=True, exist_ok=True)
    with open(LABEL_FILE, "w", encoding="utf-8") as f:
        json.dump(label_list, f, ensure_ascii=False, indent=2)
