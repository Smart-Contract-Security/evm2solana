import json
from pathlib import Path
from statistics import median, quantiles
from analyze_solang import normalize

STANDARDS_FILE = Path("logs/empirical/standards/standards.json")
SOLANG_FILE = Path("logs/empirical/solang/solang_empirical_dataset.jsonl")
RQ4_SAMPLE_FILE = Path("logs/build_dataset/sample.json")
ANALYSIS_FILE = Path("logs/empirical/standards/analysis.json")

LLM_EVAL_DIRS = [
    Path("logs/evaluate_llm"),
    Path("logs/evaluate_llm_qwen1"),
    Path("logs/evaluate_llm_deepseek_flash1"),
    Path("logs/evaluate_llm_deepseek_flash2"),
]

CASES = ["dataset", "llm_study_pure_llm", "llm_study_feedback", "llm_study_knowledge_feedback"]
TIERS = ["L1", "L2", "L3", "L4"]
SIZE_GROUPS = ["Q1", "Q2", "Q3", "Q4"]

def load_jsonl(path: Path) -> list[dict]:
    records = []
    with open(path, encoding="utf-8") as f:
        for line in f:
            if line.strip():
                records.append(json.loads(line))
    return records

def compile_stats(records: list[dict]) -> dict:
    success = 0
    infra_failed = 0
    error_counts = []
    normalized_counts = []
    for r in records:
        if r["success"]:
            success += 1
        elif r["infra_failed"]:
            infra_failed += 1
        else:
            normalized = set()
            for message in r["errors"]:
                normalized.add(normalize(message))
            error_counts.append(len(set(r["errors"])))
            normalized_counts.append(len(normalized))

    stats = {
        "projects": len(records),
        "success": success,
        "failed": len(error_counts),
        "infra_failed": infra_failed,
    }
    if error_counts:
        stats["median_errors"] = median(error_counts)
        stats["median_normalized_errors"] = median(normalized_counts)

    return stats

if __name__ == "__main__":
    with open(STANDARDS_FILE, encoding="utf-8") as f:
        projects = json.load(f)["projects"]

    labels_of = {}
    label_count = {}
    combination_count = {}
    all_lines = []
    for address, project in projects.items():
        labels = project["standards"] or ["none"]
        labels_of[address] = labels
        for label in labels:
            label_count[label] = label_count.get(label, 0) + 1
        combination = " + ".join(labels)
        combination_count[combination] = combination_count.get(combination, 0) + 1
        all_lines.append(project["source_lines"])
    label_order = ["all"] + sorted(label_count, key=lambda label: -label_count[label])

    q1, q2, q3 = quantiles(all_lines, n=4)
    size_group = {}
    for address, project in projects.items():
        if project["source_lines"] <= q1:
            size_group[address] = "Q1"
        elif project["source_lines"] <= q2:
            size_group[address] = "Q2"
        elif project["source_lines"] <= q3:
            size_group[address] = "Q3"
        else:
            size_group[address] = "Q4"

    solang_records = {}
    for r in load_jsonl(SOLANG_FILE):
        solang_records[r["address"].lower()] = r

    rq2 = {}
    for label in label_order:
        records = []
        lines = []
        by_size = {}
        for address, project in projects.items():
            if label != "all" and label not in labels_of[address]:
                continue
            records.append(solang_records[address])
            lines.append(project["source_lines"])
            group = size_group[address]
            if group not in by_size:
                by_size[group] = []
            by_size[group].append(solang_records[address])

        entry = compile_stats(records)
        entry["share_pct"] = round(len(records) * 100 / len(projects), 1)
        entry["median_source_lines"] = median(lines)
        entry["by_size"] = {}
        for group in SIZE_GROUPS:
            if group in by_size:
                entry["by_size"][group] = compile_stats(by_size[group])
        rq2[label] = entry

    with open(RQ4_SAMPLE_FILE, encoding="utf-8") as f:
        sample_list = json.load(f)["sample_list"]

    rq4 = {}
    for label in label_order:
        tiers = {}
        lines = []
        for item in sample_list:
            address = item["address"].lower()
            if label != "all" and label not in labels_of[address]:
                continue
            tiers[item["tier"]] = tiers.get(item["tier"], 0) + 1
            lines.append(projects[address]["source_lines"])
        if not lines:
            continue
        rq4[label] = {
            "projects": len(lines),
            "tiers": dict(sorted(tiers.items())),
            "median_source_lines": median(lines),
            "runs": {},
        }
    rq4 = dict(sorted(rq4.items(), key=lambda kv: (kv[0] != "all", -kv[1]["projects"])))

    for eval_dir in LLM_EVAL_DIRS:
        case_records = {}
        crashed = set()
        for case in CASES:
            records = []
            for tier in TIERS:
                records.extend(load_jsonl(eval_dir / "compile" / case / f"compile_{tier}.jsonl"))
            case_records[case] = records
            for r in records:
                if r.get("infra_failed", False):
                    crashed.add(r["address"].lower())

        for label in rq4:
            run = {}
            for case in CASES:
                success = 0
                error_counts = []
                for r in case_records[case]:
                    address = r["address"].lower()
                    if label != "all" and label not in labels_of[address]:
                        continue
                    if r["success"]:
                        success += 1
                    if address not in crashed:
                        error_counts.append(len(set(r["errors"])))
                run[case] = {"success": success, "no_crash_projects": len(error_counts)}
                if error_counts:
                    run[case]["median_errors"] = median(error_counts)
            rq4[label]["runs"][eval_dir.name] = run

    analysis = {
        "total_projects": len(projects),
        "source_lines_quartiles": {"Q1": q1, "Q2": q2, "Q3": q3},
        "combinations": dict(sorted(combination_count.items(), key=lambda kv: -kv[1])),
        "rq2": rq2,
        "rq4": rq4,
    }

    ANALYSIS_FILE.parent.mkdir(parents=True, exist_ok=True)
    with open(ANALYSIS_FILE, "w", encoding="utf-8") as f:
        json.dump(analysis, f, ensure_ascii=False, indent=2)