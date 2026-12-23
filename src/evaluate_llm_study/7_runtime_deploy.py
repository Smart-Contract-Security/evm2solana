import os
import base64
import hashlib
import json
import re
import subprocess
import time
from pathlib import Path
import requests
from solders.hash import Hash
from solders.instruction import AccountMeta, Instruction
from solders.keypair import Keypair
from solders.pubkey import Pubkey
from solders.system_program import CreateAccountParams, create_account
from solders.transaction import Transaction

HERE = Path(__file__).resolve()
os.chdir(HERE.parents[2])

TOOLS_BIN = Path("runtime_validation/.tools/solana-release/bin").resolve()
os.environ["PATH"] = f"{TOOLS_BIN}:{os.environ['PATH']}"
os.environ.update(NO_PROXY="127.0.0.1,localhost", no_proxy="127.0.0.1,localhost")

WORK_DIR = Path("runtime_validation/.work")
BUILD_DIR = WORK_DIR / "build"
INSTANCES = Path("results/runtime_validation/instances.json")
RESULT_FILE = Path("results/runtime_validation/deploy.json")
LOG_FILE = Path("logs/runtime_validation/deploy.json")
PORT = 18899
URL = f"http://127.0.0.1:{PORT}"
POLL_INTERVAL = 0.2
TX_TIMEOUT = 30
STARTUP_TIMEOUT = 60
DATA_SPACE = 16384

def rpc(method, *params):
    data = requests.post(URL, json={"jsonrpc": "2.0", "id": 1, "method": method, "params": list(params)}, timeout=10).json()
    if "error" in data:
        raise RuntimeError(data["error"])
    return data["result"]

def send(instructions, signers) -> dict:
    blockhash = Hash.from_string(rpc("getLatestBlockhash")["value"]["blockhash"])
    tx = Transaction.new_signed_with_payer(instructions, signers[0].pubkey(), signers, blockhash)
    sig = rpc("sendTransaction", base64.b64encode(bytes(tx)).decode(), {"encoding": "base64", "skipPreflight": True})
    deadline = time.monotonic() + TX_TIMEOUT
    while time.monotonic() < deadline:
        rec = rpc("getTransaction", sig, {"commitment": "confirmed", "encoding": "json", "maxSupportedTransactionVersion": 0})
        if rec:
            return rec["meta"]
        time.sleep(POLL_INTERVAL)
    raise TimeoutError(sig)

def extract_seeds(ported_dir: Path) -> list[bytes]:
    seeds = []
    for p in sorted(ported_dir.rglob("*.sol")):
        for s in re.findall(r'@seed\(\s*"([^"]+)"\s*\)', p.read_text("utf-8", errors="ignore")):
            seeds.append(s.encode("utf-8"))
    return seeds

def new_program(seeds: list[bytes]) -> Keypair:
    if not seeds:
        return Keypair()
    while True:
        program = Keypair()
        try:
            Pubkey.create_program_address(seeds, program.pubkey())
            return program
        except Exception:
            continue

def deploy(so_file: Path, program: Keypair, payer_file: Path) -> str:
    program_file = WORK_DIR / "program.json"
    program_file.write_text(program.to_json())
    cmd = ["solana", "-u", URL, "-k", str(payer_file), "--commitment", "confirmed",
           "program", "deploy", "--use-rpc", "--program-id", str(program_file), str(so_file)]
    proc = subprocess.run(cmd, capture_output=True, text=True, timeout=300)
    if proc.returncode == 0:
        return "deploy success"
    else:
        return (proc.stderr or proc.stdout).strip()[-300:] or f"deploy failed (exit {proc.returncode})"

def encode_arg(arg_type: str, owner: Pubkey) -> bytes:
    if arg_type == "publicKey":
        return bytes(owner)
    if arg_type == "u64":
        return (1).to_bytes(8, "little")
    if arg_type == "string":
        return (4).to_bytes(4, "little") + b"TEST"
    if arg_type == "bytes":
        return (0).to_bytes(4, "little")
    raise ValueError(arg_type)

def initialize(idl: dict, seeds: list[bytes], program: Keypair, payer: Keypair):
    new = next(ix for ix in idl["instructions"] if ix["name"] == "new")
    data_key = Keypair()
    signers, prep = [payer], []
    if seeds:
        data = Pubkey.create_program_address(seeds, program.pubkey())
    else:
        data = data_key.pubkey()
        signers.append(data_key)
        if not any(a["name"] == "systemProgram" for a in new["accounts"]):
            lamports = rpc("getMinimumBalanceForRentExemption", DATA_SPACE)
            prep.append(create_account(CreateAccountParams(
                from_pubkey=payer.pubkey(), to_pubkey=data, lamports=lamports,
                space=DATA_SPACE, owner=program.pubkey())))

    accounts = {"dataAccount": data, "systemProgram": Pubkey.default()}
    metas = [AccountMeta(accounts.get(a["name"], payer.pubkey()), a["isSigner"], a["isMut"]) for a in new["accounts"]]
    args = b"".join(encode_arg(a["type"], payer.pubkey()) for a in new["args"])
    discriminator = hashlib.sha256(b"global:new").digest()[:8]

    meta = send([*prep, Instruction(program.pubkey(), discriminator + args, metas)], signers)
    if meta["err"]:
        return {"err": meta["err"], "logs": meta["logMessages"][-5:]}
    else:
        return None
    
if __name__ == "__main__":
    instances = json.loads(INSTANCES.read_text("utf-8"))
    WORK_DIR.mkdir(parents=True, exist_ok=True)
    payer = Keypair()
    payer_file = WORK_DIR / "payer.json"
    payer_file.write_text(payer.to_json())

    validator = subprocess.Popen(
        ["solana-test-validator", "--quiet", "--reset", "--ledger", str(WORK_DIR / "ledger"),
         "--mint", str(payer.pubkey()), "--bind-address", "127.0.0.1",
         "--rpc-port", str(PORT), "--faucet-port", str(PORT + 2), "--gossip-port", str(PORT + 3),
         "--dynamic-port-range", f"{PORT + 10}-{PORT + 90}"],
        stdout = subprocess.DEVNULL, stderr=subprocess.DEVNULL
    )

    results = []
    try:
        deadline = time.monotonic() + STARTUP_TIMEOUT
        while time.monotonic() < deadline:
            try:
                if rpc("getHealth") == "ok":
                    break
            except Exception:
                pass
            time.sleep(POLL_INTERVAL)
        else:
            raise TimeoutError("solana-test-validator startup timed out")

        for item in instances:
            name = item["contract_name"]
            out_dir = BUILD_DIR / item["instance_id"]
            idl = json.loads((out_dir / f"{name}.json").read_text("utf-8"))
            seeds = extract_seeds(Path(item["ported_dir"]))
            program = new_program(seeds)
            record = {"instance_id": item["instance_id"], "program_id": str(program.pubkey()),
                      "deployed": False, "initialized": False, "error": None}
            deploy_result = deploy(out_dir / f"{name}.so", program, payer_file)
            if deploy_result != "deploy success":
                record["error"] = deploy_result
            else:
                record["deployed"] = True
                error = initialize(idl, seeds, program, payer)
                record["initialized"] = error is None 
                record["error"] = error
            results.append(record)
    finally:
        validator.terminate()
        validator.wait()

    RESULT_FILE.write_text(json.dumps(results, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    LOG_FILE.write_text(json.dumps({
        "total": len(results),
        "deployed": sum(r["deployed"] for r in results),
        "initialized": sum(r["initialized"] for r in results),
    }, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
