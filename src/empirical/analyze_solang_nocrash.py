import json
import re
from collections import Counter
from pathlib import Path
from statistics import median, mean, stdev, quantiles

RESULTS_FILE = Path("logs/empirical/solang/solang_empirical_dataset.jsonl")
ANALYSIS_FILE = Path("logs/empirical/solang/solang_compile_analysis_nocrash.json")

def normalize(message: str) -> str:
    message = re.sub(r"'[^']*'", "'<*>'", message)
    return re.sub(r"\d+", "<*>", message)

def distribution(counts: list[int]) -> dict:
    counts = sorted(counts)
    q1, q2, q3 = quantiles(counts, n=4)
    return {
        "min": counts[0],
        "Q1": q1,
        "Q2": q2,
        "Q3": q3,
        "max": counts[-1],
        "mean": round(mean(counts), 1),
        "stdev": round(stdev(counts), 1),
    }

if __name__ == "__main__":
    results = []
    with open(RESULTS_FILE, encoding="utf-8") as f:
        for line in f:
            if line.strip():
                results.append(json.loads(line))

    total = len(results)
    success_count = sum(1 for r in results if r["success"])
    infra_failed = [r for r in results if r["infra_failed"]]
    failed = [r for r in results if not r["success"] and not r["infra_failed"]]

    # Collect all raw error messages across all failed contracts
    all_errors: list[str] = []
    for r in failed:
        all_errors.extend(r.get("errors", []))

    top_errors = Counter(all_errors).most_common(50)

    # Distinct error types per failed contract, by raw and by normalized message
    error_distribution = distribution([len(set(r["errors"])) for r in failed])
    normalized_distribution = distribution([len({normalize(m) for m in r["errors"]}) for r in failed])

    report = {
        "summary": {
            "total": total,
            "success": success_count,
            "failed": len(failed),
            "infra_failed": len(infra_failed),
            "total_error_messages": len(all_errors),
            "unique_error_messages": len(set(all_errors)),
            "normalized_error_messages": len({normalize(m) for m in all_errors}),
        },
        "top_errors_by_occurrence": [
            {"message": msg, "count": cnt} for msg, cnt in top_errors
        ],
        "unique_errors_per_contract": error_distribution,
        "normalized_errors_per_contract": normalized_distribution,
    }

    ANALYSIS_FILE.parent.mkdir(parents=True, exist_ok=True)
    with open(ANALYSIS_FILE, "w", encoding="utf-8") as f:
        json.dump(report, f, ensure_ascii=False, indent=2)

