import base64
import hashlib
import importlib
import random
import time
import json
import os
import re
import subprocess
import sys
from pathlib import Path 
from eth_tester import EthereumTester, PyEVMBackend
from solders.compute_budget import set_compute_unit_limit
from solders.hash import Hash
from solders.instruction import AccountMeta, Instruction
from solders.keypair import Keypair
from solders.pubkey import Pubkey
from solders.system_program import CreateAccountParams, TransferParams, transfer, create_account
from solders.transaction import Transaction
from web3 import EthereumTesterProvider, Web3

HERE = Path(__file__).resolve()
sys.path.insert(0, str(HERE.parents[1]))
os.chdir(HERE.parents[2])
from empirical.compile_solc import build_standard_json, collect_source_files, switch_solc_version
interface_diff = importlib.import_module("5_interface_diff")
runtime_deploy = importlib.import_module("7_runtime_deploy")

INSTANCES = Path("results/runtime_validation/instances.json")
DEPLOY_RESULTS = Path("results/runtime_validation/deploy.json")
RESULT_FILE = Path("results/runtime_validation/differential.json")
LOG_FILE = Path("logs/runtime_validation/differential.json")

CLOCK_SYSVAR = Pubkey.from_string("SysvarC1ock11111111111111111111111111111111")
MAX_RETURN_DATA = 1024
OTHER_LAMPORTS = 10_000_000_000
EVM_GAS_LIMIT = 16_777_216
SOLANA_CU_LIMIT = 1_400_000

SEED = random.randint(0, 2 ** 32 - 1)
ROUNDS = 3
SEQUENCES = 5
VERDICT_RANK = {"UNTESTED": 0, "REVERTED": 1, "MATCH": 2, "DIFF": 3, "MISSING": 4}
CALLERS = ["owner", "other"]
ADDRESS_ROLES = ["owner", "recipient", "other", "zero"]
UINT_POOL = [0, 1, 100, 10 ** 6, 4_000_000_000, 2 ** 64, 2 ** 128, 2 ** 200]
INT_POOL = [0, 1, -1, 100, -100, 2 ** 64, -(2 ** 64), 2 ** 200]
START_TIME = int(time.time())
TIMESTAMP_WINDOW = 86_400
REUSE_PROB = 0.25

def gen_base(abi_type: str, rng: random.Random):
    if abi_type == "address":
        return ("role", rng.choice(ADDRESS_ROLES))
    if abi_type == "bool":
        return rng.choice([True, False])
    if abi_type == "string":
        return rng.choice(["", "test"])
    if abi_type == "bytes":
        return rng.choice([b"", rng.randbytes(32)])
    match = re.fullmatch(r"(u?int)(\d*)", abi_type)
    if match:
        bits = int(match.group(2) or 256)
        if match.group(1) == "uint":
            return rng.choice([v for v in UINT_POOL if v < 2 ** bits])
        return rng.choice([v for v in INT_POOL if -(2 ** (bits - 1)) <= v < 2 ** (bits - 1)])
    match = re.fullmatch(r"bytes(\d+)", abi_type)
    if match:
        n = int(match.group(1))
        return rng.choice([bytes(n), rng.randbytes(n)])
    raise ValueError(f"unsupported ABI type: {abi_type}")

def gen_value(abi_type: str, rng: random.Random, ret_refs: dict):
    base = gen_base(abi_type, rng)
    refs = ret_refs.get(abi_type)
    if refs and rng.random() < REUSE_PROB:
        return ("ret", rng.choice(refs), base)
    return base

def build_plan(abi: list, seed: int) -> tuple[list, list[dict]]:
    rng = random.Random(seed)
    ctor_args = [gen_base(i["type"], rng) for f in abi if f.get("type") == "constructor" for i in f["inputs"]]
    functions = [f for f in abi if f.get("type") == "function"]
    plan, ret_refs = [], {}
    for _ in range(ROUNDS):
        pairs = [(fn, caller) for fn in functions for caller in CALLERS]
        rng.shuffle(pairs)
        for fn, caller in pairs:
            try:
                args = [gen_value(i["type"], rng, ret_refs) for i in fn["inputs"]]
            except ValueError:
                continue
            outputs = [o["type"] for o in fn.get("outputs", [])]
            plan.append({
                "function": fn["name"],
                "args": args,
                "caller": caller,
                "is_write": fn.get("stateMutability") not in ("view", "pure"),
                "has_outputs": bool(outputs),
            })
            if len(outputs) == 1:
                ret_refs.setdefault(outputs[0], []).append(len(plan) - 1)
    return ctor_args, plan

def resolve(arg, roles: dict, step_outputs: dict):
    if isinstance(arg, tuple) and arg[0] == "role":
        return roles[arg[1]]
    if isinstance(arg, tuple) and arg[0] == "ret":
        if arg[1] in step_outputs:
            return step_outputs[arg[1]]
        return resolve(arg[2], roles, step_outputs)
    return arg

def arg_to_json(arg):
    if isinstance(arg, tuple):
        return f"{arg[0]}:{arg[1]}"
    if isinstance(arg, bytes):
        return "0x" + arg.hex()
    return arg

def unify_return_value(value, lookup: dict):
    if isinstance(value, Pubkey):
        return lookup.get(value, str(value))
    if isinstance(value, (bytes, bytearray)):
        return "0x" + bytes(value).hex()
    if isinstance(value, str) and value.startswith("0x") and len(value) == 42:
        return lookup.get(value.lower(), value.lower())
    if isinstance(value, (list, tuple)):
        return [unify_return_value(v, lookup) for v in value]
    return value

def encode_borsh(arg_type, value) -> bytes:
    if isinstance(arg_type, str):
        bits = interface_diff.bit_width(arg_type)
        if bits:
            if type(value) is not int:
                raise TypeError("expected int")
            return value.to_bytes(bits // 8, "little", signed=arg_type[0] == "i")
        if arg_type == "bool":
            return b"\x01" if value else b"\x00"
        if arg_type == "publicKey":
            return bytes(value)
        if arg_type in ("string", "bytes"):
            raw = value.encode("utf-8") if arg_type == "string" else value
            return len(raw).to_bytes(4, "little") + raw
    if isinstance(arg_type, dict):
        if "array" in arg_type:
            elem_type, n = arg_type["array"]
            if len(value) != n:
                raise ValueError("array length mismatch")
            if elem_type == "u8" and isinstance(value, (bytes, bytearray)):
                return bytes(value)
            return b"".join(encode_borsh(elem_type, v) for v in value)
        if "vec" in arg_type:
            return len(value).to_bytes(4, "little") + b"".join(encode_borsh(arg_type["vec"], v) for v in value)
    raise ValueError("unsupported type")

def decode_borsh(ret_type, data: bytes, offset: int, types: dict):
    if isinstance(ret_type, str):
        bits = interface_diff.bit_width(ret_type)
        if bits:
            size = bits // 8
            return int.from_bytes(data[offset:offset + size], "little", signed=ret_type[0] == "i"), offset + size
        if ret_type == "bool":
            return bool(data[offset]), offset + 1
        if ret_type == "publicKey":
            return Pubkey.from_bytes(data[offset:offset + 32]), offset + 32
        if ret_type in ("string", "bytes"):
            n = int.from_bytes(data[offset:offset + 4], "little")
            raw = data[offset + 4:offset + 4 + n]
            return (raw.decode("utf-8", errors="replace") if ret_type == "string" else raw), offset + 4 + n
    if isinstance(ret_type, dict):
        if "array" in ret_type:
            elem_type, n = ret_type["array"]
            if elem_type == "u8":
                return data[offset:offset + n], offset + n
            items = []
            for _ in range(n):
                item, offset = decode_borsh(elem_type, data, offset, types)
                items.append(item)
            return items, offset
        if "vec" in ret_type:
            n = int.from_bytes(data[offset:offset + 4], "little")
            offset += 4
            items = []
            for _ in range(n):
                item, offset = decode_borsh(ret_type["vec"], data, offset, types)
                items.append(item)
            return items, offset
        if "defined" in ret_type:
            values = []
            for field in types[ret_type["defined"]]:
                value, offset = decode_borsh(field["type"], data, offset, types)
                values.append(value)
            return tuple(values), offset
    raise ValueError("unsupported type")

def compile_evm(original_dir: Path, contract_name: str) -> tuple[list, str]:
    meta = json.loads((original_dir / "metadata.json").read_text("utf-8"))
    switch_result = switch_solc_version(meta.get("compiler_version", ""))
    if not switch_result["success"]:
        raise RuntimeError(switch_result["errors"][0])

    settings = dict(meta.get("solc_settings") or {})
    if tuple(int(x) for x in switch_result["version"].split(".")) >= (0, 8, 25):
        settings["evmVersion"] = "cancun"
    settings["outputSelection"] = {"*": {"*": ["abi", "evm.bytecode.object"]}}

    standard_json = build_standard_json(collect_source_files(original_dir), settings)
    proc = subprocess.run(["solc", "--standard-json"], input=json.dumps(standard_json), capture_output=True, text=True, timeout=60)
    output = json.loads(proc.stdout)
    for file_contracts in output.get("contracts", {}).values():
        if contract_name in file_contracts:
            return file_contracts[contract_name]["abi"], file_contracts[contract_name]["evm"]["bytecode"]["object"]
    raise RuntimeError(f"EVM compile failed for {contract_name}")

def run_evm(abi: list, bytecode: str, ctor_args: list, plan: list) -> list[dict]:
    w3 = Web3(EthereumTesterProvider(EthereumTester(backend=PyEVMBackend())))
    accounts = w3.eth.accounts
    roles = {"owner": accounts[0], "recipient": accounts[1], "other": accounts[2], "zero": "0x" + "00" * 20}
    lookup = {v.lower(): k for k, v in roles.items()}

    constructor = w3.eth.contract(abi=abi, bytecode=bytecode).constructor(*[resolve(a, roles, {}) for a in ctor_args])
    receipt = w3.eth.wait_for_transaction_receipt(constructor.transact({"from": roles["owner"]}))
    contract = w3.eth.contract(address=receipt["contractAddress"], abi=abi)

    results, step_outputs = [], {}
    for index, step in enumerate(plan):
        call = getattr(contract.functions, step["function"])(*[resolve(a, roles, step_outputs) for a in step["args"]])
        sender = {"from": roles[step["caller"]], "gas": EVM_GAS_LIMIT}
        try:
            value = call.call(sender, block_identifier="pending") if step["has_outputs"] else None
            if step["is_write"]:
                tx_receipt = w3.eth.wait_for_transaction_receipt(call.transact(sender))
                if tx_receipt["status"] != 1:
                    raise RuntimeError("transaction status 0")
        except Exception as e:
            results.append({"status": "reverted", "value": None, "error": str(e)[:160]})
            continue
        if value is not None:
            step_outputs[index] = bytes(value) if isinstance(value, bytearray) else value
        results.append({"status": "success", "value": unify_return_value(value, lookup), "error": None})
    return results

def start_validator(payer: Keypair) -> subprocess.Popen:
    port = runtime_deploy.PORT
    validator = subprocess.Popen(
        [
         "solana-test-validator", "--quiet", "--reset", "--ledger", str(runtime_deploy.WORK_DIR / "ledger"),
         "--mint", str(payer.pubkey()), "--bind-address", "127.0.0.1",
         "--rpc-port", str(port), "--faucet-port", str(port + 2), "--gossip-port", str(port + 3),
         "--dynamic-port-range", f"{port + 10}-{port + 90}"
        ],
        stdout = subprocess.DEVNULL, stderr = subprocess.DEVNULL,
    )
    deadline = time.monotonic() + runtime_deploy.STARTUP_TIMEOUT
    while time.monotonic() < deadline:
        try:
            if runtime_deploy.rpc("getHealth") == "ok":
                return validator
        except Exception:
            pass
        time.sleep(runtime_deploy.POLL_INTERVAL)
    validator.terminate()
    validator.wait()
    raise TimeoutError("solana-test-validator startup timed out")

def discriminator(name: str) -> bytes:
    out = []
    for i, ch in enumerate(name):
        if i > 0 and ch.isupper() and (name[i - 1].islower() or name[i - 1].isdigit()):
            out.append("_")
        out.append(ch.lower())
    return hashlib.sha256(f"global:{''.join(out)}".encode("utf-8")).digest()[:8]

def new_keypair(key_rng: random.Random) -> Keypair:
    return Keypair.from_seed(key_rng.randbytes(32))

def new_program(seeds: list[bytes], key_rng: random.Random) -> Keypair:
    while True:
        program = new_keypair(key_rng)
        if not seeds:
            return program
        try:
            Pubkey.create_program_address(seeds, program.pubkey())
            return program
        except Exception:
            continue

def encode_new_args(new_args: list, ctor_args: list, payer: Keypair) -> bytes:
    out = b""
    if ctor_args:
        if len(ctor_args) != len(new_args):
            raise RuntimeError("constructor arity mismatch")
        for a, v in zip(new_args, ctor_args):
            out += encode_borsh(a["type"], v)
    else:
        for a in new_args:
            out += runtime_deploy.encode_arg(a["type"], payer.pubkey())
    return out

def initialize(idl: dict, seeds: list[bytes], program: Keypair, payer: Keypair, ctor_args: list, key_rng: random.Random) -> Pubkey:
    new = None
    for ix in idl["instructions"]:
        if ix["name"] == "new":
            new = ix
            break
    if new is None:
        raise RuntimeError("new instruction missing")
    data_key = new_keypair(key_rng)
    signers, prep = [payer], []
    if seeds:
        data = Pubkey.create_program_address(seeds, program.pubkey())
    else:
        data = data_key.pubkey()
        signers.append(data_key)
        has_system_program = False
        for a in new["accounts"]:
            if a["name"] == "systemProgram":
                has_system_program = True
                break
        if not has_system_program:
            lamports = runtime_deploy.rpc("getMinimumBalanceForRentExemption", runtime_deploy.DATA_SPACE)
            prep.append(create_account(CreateAccountParams(
                from_pubkey=payer.pubkey(), to_pubkey=data, lamports=lamports,
                space=runtime_deploy.DATA_SPACE, owner=program.pubkey()
            )))
    
    metas = []
    for a in new["accounts"]:
        if a["name"] == "dataAccount":
            pubkey = data
        elif a["name"] == "systemProgram":
            pubkey = Pubkey.default()
        elif a["name"] == "payer":
            pubkey = payer.pubkey()
        else:
            raise RuntimeError("unknown new account")
        metas.append(AccountMeta(pubkey, a["isSigner"], a["isMut"]))

    args = encode_new_args(new["args"], ctor_args, payer)
    meta = runtime_deploy.send([*prep, Instruction(program.pubkey(), discriminator("new") + args, metas)], signers)
    if meta["err"]:
        raise RuntimeError(f"initialize failed: {meta['err']}")
    return data

def execute(instruction: Instruction, signer: Keypair, is_write: bool) -> dict:
    tx_instructions = [set_compute_unit_limit(SOLANA_CU_LIMIT), instruction]
    if is_write:
        meta = runtime_deploy.send(tx_instructions, [signer])
        return {"err": meta["err"], "logs": meta.get("logMessages") or [], "return_data": meta.get("returnData")}
    blockhash = Hash.from_string(runtime_deploy.rpc("getLatestBlockhash")["value"]["blockhash"])
    tx = Transaction.new_signed_with_payer(tx_instructions, signer.pubkey(), [signer], blockhash)
    simulation_result = runtime_deploy.rpc("simulateTransaction", base64.b64encode(bytes(tx)).decode(), {
        "encoding": "base64", "sigVerify": False, "replaceRecentBlockhash": True, "commitment": "confirmed"})["value"]
    return {"err": simulation_result["err"], "logs": simulation_result.get("logs") or [], "return_data": simulation_result.get("returnData")}

def run_solana(item: dict, ctor_args: list, plan: list, payer: Keypair, other: Keypair, payer_file: Path, key_rng: random.Random) -> list[dict]:
    name = item["contract_name"]
    out_dir = runtime_deploy.BUILD_DIR / item["instance_id"]
    idl = json.loads((out_dir / f"{name}.json").read_text("utf-8"))
    seeds = runtime_deploy.extract_seeds(Path(item["ported_dir"]))
    program = new_program(seeds, key_rng)
    deploy_result = runtime_deploy.deploy(out_dir / f"{name}.so", program, payer_file)
    if deploy_result != "deploy success":
        raise RuntimeError(deploy_result)

    roles = {"owner": payer.pubkey(), "recipient": new_keypair(key_rng).pubkey(), "other": other.pubkey(), "zero": Pubkey.default()}
    data = initialize(idl, seeds, program, payer, [resolve(a, roles, {}) for a in ctor_args], key_rng)
    lookup = {v: k for k, v in roles.items()}
    lookup[data] = "data_account"

    instructions = {}
    for ix in idl["instructions"]:
        instructions[ix["name"]] = ix

    types = {}
    for t in idl.get("types", []):
        if t["type"]["kind"] == "struct":
            types[t["name"]] = t["type"]["fields"]

    results, step_outputs = [], {}
    for index, step in enumerate(plan):
        ix = instructions.get(step["function"])
        if ix is None:
            results.append({"status": "missing", "value": None, "error": "instruction missing from IDL"})
            continue
        args = [resolve(a, roles, step_outputs) for a in step["args"]]
        if len(args) != len(ix["args"]):
            results.append({"status": "arity_mismatch", "value": None,
                            "error": f"arity mismatch: evm {len(args)}, solana {len(ix['args'])}"})
            continue
        try:
            encoded = b""
            for a, v in zip(ix["args"], args):
                encoded += encode_borsh(a["type"], v)
        except OverflowError as e:
            results.append({"status": "out_of_range", "value": None, "error": str(e)})
            continue
        except (ValueError, TypeError) as e:
            results.append({"status": "type_mismatch", "value": None, "error": str(e)[:160]})
            continue

        if step["caller"] == "owner":
            signer = payer
        else:
            signer = other
        metas = []
        for a in ix["accounts"]:
            if a["name"] == "dataAccount":
                pubkey = data
            elif a["name"] == "systemProgram":
                pubkey = Pubkey.default()
            elif a["name"] == "clock":
                pubkey = CLOCK_SYSVAR
            elif a["name"] == "payer":
                pubkey = signer.pubkey()
            else:
                raise RuntimeError("unknown account")
            metas.append(AccountMeta(pubkey, a["isSigner"], a["isMut"]))

        ix_data = discriminator(step["function"]) + encoded
        outcome = execute(Instruction(program.pubkey(), ix_data, metas), signer, step["is_write"])
        readonly_retry = False
        if not step["is_write"] and "ReadonlyDataModified" in str(outcome["err"]):
            readonly_retry = True
            retry_metas = []
            for a in metas:
                retry_metas.append(AccountMeta(a.pubkey, a.is_signer, a.is_writable or a.pubkey == data))
            outcome = execute(Instruction(program.pubkey(), ix_data, retry_metas), signer, step["is_write"])
        if outcome["err"]:
            tail = ""
            for line in outcome["logs"]:
                if "Program log:" in line or "failed:" in line:
                    tail = line
            results.append({"status": "reverted", "value": None, "error": f"{outcome['err']} | {tail}"[:200],
                            "readonly_retry": readonly_retry})
            continue

        value = None
        if ix.get("returns") is not None:
            raw = base64.b64decode(outcome["return_data"]["data"][0]) if outcome["return_data"] else b""
            value, _ = decode_borsh(ix["returns"], raw.ljust(MAX_RETURN_DATA, b"\0"), 0, types)
            if value is not None:
                step_outputs[index] = value
        results.append({"status": "success", "value": unify_return_value(value, lookup), "error": None,
                        "readonly_retry": readonly_retry})
    return results

def classify_bytes32(value):
    if isinstance(value, str) and value.startswith("0x") and len(value) == 66:
        return "zero_id" if int(value, 16) == 0 else "nonzero_id"
    if isinstance(value, list):
        return [classify_bytes32(v) for v in value]
    return value

def same_value(a, b) -> bool:
    if isinstance(a, list) and isinstance(b, list):
        if len(a) != len(b):
            return False
        for x, y in zip(a, b):
            if not same_value(x, y):
                return False
        return True
    if type(a) is int and type(b) is int and a != b:
        if abs(a - START_TIME) < TIMESTAMP_WINDOW and abs(b - START_TIME) < TIMESTAMP_WINDOW:
            return True
        return False
    return a == b

def compare_step(evm: dict, sol: dict, is_write: bool) -> tuple[str, str]:
    if sol["status"] == "missing":
        return "MISSING", sol["error"]
    if sol["status"] in ("arity_mismatch", "type_mismatch"):
        return "DIFF", sol["error"]
    if sol["status"] == "out_of_range":
        if evm["status"] == "reverted":
            return "REVERTED", "evm reverted and solana out of range"
        return "DIFF", sol["error"]
    if evm["status"] != sol["status"]:
        return "DIFF", f"evm {evm['status']}, solana {sol['status']}: {evm['error'] or sol['error']}"
    if evm["status"] == "reverted":
        return "REVERTED", "both reverted"
    evm_value, sol_value = evm["value"], sol["value"]
    if is_write:
        evm_value, sol_value = classify_bytes32(evm_value), classify_bytes32(sol_value)
    if same_value(evm_value, sol_value):
        return "MATCH", "matched"
    return "DIFF", f"return mismatch: evm {evm['value']}, solana {sol['value']}"

def has_same_input(args: list, step_verdicts: list[str], same_inputs: list[bool]) -> bool:
    for arg in args:
        if isinstance(arg, tuple) and arg[0] == "ret":
            if step_verdicts[arg[1]] in ("DIFF", "MISSING"):
                return False
            if not same_inputs[arg[1]]:
                return False
    return True

if __name__ == "__main__":
    instances = {}
    for entry in json.loads(INSTANCES.read_text("utf-8")):
        instances[entry["instance_id"]] = entry

    initialized = []
    for record in json.loads(DEPLOY_RESULTS.read_text("utf-8")):
        if record["initialized"]:
            initialized.append(record["instance_id"])
    runtime_deploy.WORK_DIR.mkdir(parents=True, exist_ok=True)
    key_rng = random.Random(SEED)
    payer, other = new_keypair(key_rng), new_keypair(key_rng)
    payer_file = runtime_deploy.WORK_DIR / "payer.json"
    payer_file.write_text(payer.to_json())

    validator = start_validator(payer)
    results = []
    try:
        runtime_deploy.send([transfer(TransferParams(from_pubkey=payer.pubkey(), to_pubkey=other.pubkey(), lamports=OTHER_LAMPORTS))], [payer])
        for instance_id in initialized:
            item = instances[instance_id]
            abi, bytecode = compile_evm(Path(item["original_dir"]), item["contract_name"])
            verdicts = {}
            for f in abi:
                if f.get("type") == "function":
                    verdicts[f["name"]] = "UNTESTED"
            steps = []
            readonly_functions = set()
            for sequence in range(SEQUENCES):
                ctor_args, plan = build_plan(abi, SEED + sequence)
                evm_results = run_evm(abi, bytecode, ctor_args, plan)
                sol_results = run_solana(item, ctor_args, plan, payer, other, payer_file, key_rng)
                step_verdicts = []
                same_inputs = []
                for step, evm, sol in zip(plan, evm_results, sol_results):
                    verdict, reason = compare_step(evm, sol, step["is_write"])
                    same_input = has_same_input(step["args"], step_verdicts, same_inputs)
                    step_verdicts.append(verdict)
                    same_inputs.append(same_input)
                    steps.append({
                        "sequence": sequence, "function": step["function"], "caller": step["caller"],
                        "args": [arg_to_json(a) for a in step["args"]],
                        "same_input": same_input, "verdict": verdict, "reason": reason, "evm": evm, "solana": sol,
                    })
                    if sol.get("readonly_retry"):
                        readonly_functions.add(step["function"])
                    if not same_input:
                        continue
                    fn_name = step["function"]
                    old_verdict = verdicts[fn_name]
                    if VERDICT_RANK[verdict] > VERDICT_RANK[old_verdict]:
                        verdicts[fn_name] = verdict

            final = list(verdicts.values())
            results.append({
                "instance_id": instance_id,
                "run_id": item["run_id"],
                "contract_name": item["contract_name"],
                "functions": len(final),
                "match": final.count("MATCH"),
                "diff": final.count("DIFF"),
                "missing": final.count("MISSING"),
                "reverted": final.count("REVERTED"),
                "untested": final.count("UNTESTED"),
                "readonly_retry": len(readonly_functions),
                "verdicts": verdicts,
                "steps": steps,
            })
            RESULT_FILE.write_text(json.dumps(results, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    finally:
        validator.terminate()
        validator.wait()

    summary = {
        "seed": SEED,
        "instances": len(results),
        "functions": 0, "match": 0, "diff": 0, "missing": 0, "reverted": 0, "untested": 0, "readonly_retry": 0,
        "by_run": {},
    }
    for r in results:
        run_id = r["run_id"]
        if run_id not in summary["by_run"]:
            summary["by_run"][run_id] = {
                "instances": 0, "functions": 0, "match": 0, "diff": 0, "missing": 0, "reverted": 0, "untested": 0, "readonly_retry": 0,
            }
        bucket = summary["by_run"][run_id]
        bucket["instances"] += 1
        for key in ["functions", "match", "diff", "missing", "reverted", "untested", "readonly_retry"]:
            summary[key] += r[key]
            bucket[key] += r[key]
    LOG_FILE.write_text(json.dumps(summary, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")