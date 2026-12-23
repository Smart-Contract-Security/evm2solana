import json
import os
import shutil
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve()
os.chdir(HERE.parents[2])

RUNTIME_DIR = Path("runtime_validation")
RESULTS_DIR = Path("results/runtime_validation")
LOG_FILE = Path("logs/runtime_validation/build_instances.json")

RUNS = [
    ("V4-Pro",     "logs/evaluate_llm",                 "results/deepseek"),
    ("Qwen3.8",    "logs/evaluate_llm_qwen1",           "results/qwen1"),
    ("V4-Flash 1", "logs/evaluate_llm_deepseek_flash1", "results/deepseek_flash1"),
    ("V4-Flash 2", "logs/evaluate_llm_deepseek_flash2", "results/deepseek_flash2"),
]

def verify_solang_build(ported_dir: Path, out_dir: Path, contract_name: str) -> bool:
    if out_dir.exists():
        shutil.rmtree(out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    sources = sorted(str(p.relative_to(ported_dir)) for p in ported_dir.rglob("*.sol"))
    cmd = ["solang", "compile", "--target", "solana", "--output", str(out_dir.resolve()), "-I", ".", *sources]
    subprocess.run(cmd, cwd=ported_dir, capture_output=True, text=True, timeout=300)
    so_file = out_dir / f"{contract_name}.so"
    idl_file = out_dir / f"{contract_name}.json"
    return so_file.exists() and idl_file.exists()

if __name__ == "__main__":
    instances = []
    build_root = RUNTIME_DIR / ".work" / "build"

    for run_id, eval_dir, res_dir in RUNS:
        diff_file = Path(eval_dir) / "interface_diff" / "interface_diff.json"
        data = json.loads(diff_file.read_text("utf-8"))
        for p in data["per_project"]:
            tier, addr, contract = p["tier"], p["address"], p["contract"]
            orig_rel = f"dataset/{tier}/{addr}"
            port_rel = f"{res_dir}/llm_study_knowledge_feedback/{tier}/{addr}"
            meta = json.loads((Path(orig_rel) / "metadata.json").read_text("utf-8"))

            instance_id = f"{run_id}_{tier}_{addr[:10]}_{contract}"
            instances.append({
                "instance_id": instance_id,
                "run_id": run_id,
                "tier": tier,
                "address": addr,
                "contract_name": contract,
                "evm_compiler": meta.get("compiler_version", ""),
                "original_dir":orig_rel,
                "ported_dir": port_rel,
                "evm_functions": p["evm_functions"],
                "interface_divergences": sum(p["divergence_counts"].values()),
            })

    RESULTS_DIR.mkdir(parents=True, exist_ok=True)
    out_path = RESULTS_DIR / "instances.json"
    out_path.write_text(json.dumps(instances, indent=2) + "\n", encoding="utf-8")

    failed = []
    for item in instances:
        compiled = verify_solang_build(
            Path(item["ported_dir"]),
            build_root / item["instance_id"],
            item["contract_name"],
        )
        if not compiled:
            failed.append(item["instance_id"])

    LOG_FILE.parent.mkdir(parents=True, exist_ok=True)
    LOG_FILE.write_text(
        json.dumps(
            {"total": len(instances), "passed": len(instances) - len(failed), "failed": failed},
            ensure_ascii=False,
            indent=2,
        ) + "\n",
        encoding="utf-8",
    )