import json
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve()
sys.path.insert(0, str(HERE.parents[1]))

from scan_pattern.solc_ast import (
    COMPILE_TIMEOUT,
    build_standard_json,
    find_line_in_source,
    switch_solc_version,
)

EMPIRICAL_DATASET_DIR = Path("empirical/dataset")
RESULT_FILE = Path("logs/empirical/standards/standards.json")

STANDARDS = {
    # https://eips.ethereum.org/EIPS/eip-20
    "ERC-20": [
        "totalSupply()",
        "balanceOf(address)",
        "transfer(address,uint256)",
        "transferFrom(address,address,uint256)",
        "approve(address,uint256)",
        "allowance(address,address)",
    ],
    # https://eips.ethereum.org/EIPS/eip-721
    "ERC-721": [
        "balanceOf(address)",
        "ownerOf(uint256)",
        "safeTransferFrom(address,address,uint256,bytes)",
        "safeTransferFrom(address,address,uint256)",
        "transferFrom(address,address,uint256)",
        "approve(address,uint256)",
        "setApprovalForAll(address,bool)",
        "getApproved(uint256)",
        "isApprovedForAll(address,address)",
    ],
    # https://eips.ethereum.org/EIPS/eip-1155
    "ERC-1155": [
        "safeTransferFrom(address,address,uint256,uint256,bytes)",
        "safeBatchTransferFrom(address,address,uint256[],uint256[],bytes)",
        "balanceOf(address,uint256)",
        "balanceOfBatch(address[],uint256[])",
        "setApprovalForAll(address,bool)",
        "isApprovedForAll(address,address)",
    ],
    # https://eips.ethereum.org/EIPS/eip-4626
    "ERC-4626": [
        "asset()",
        "totalAssets()",
        "convertToShares(uint256)",
        "convertToAssets(uint256)",
        "maxDeposit(address)",
        "previewDeposit(uint256)",
        "deposit(uint256,address)",
        "maxMint(address)",
        "previewMint(uint256)",
        "mint(uint256,address)",
        "maxWithdraw(address)",
        "previewWithdraw(uint256)",
        "withdraw(uint256,address,address)",
        "maxRedeem(address)",
        "previewRedeem(uint256)",
        "redeem(uint256,address,address)",
    ],
    # https://eips.ethereum.org/EIPS/eip-173
    "ERC-173": [
        "owner()",
        "transferOwnership(address)",
    ],
    # https://docs.openzeppelin.com/contracts/5.x/api/access#IAccessControl
    "AccessControl": [
        "hasRole(bytes32,address)",
        "getRoleAdmin(bytes32)",
        "grantRole(bytes32,address)",
        "revokeRole(bytes32,address)",
        "renounceRole(bytes32,address)",
    ],
    # https://eips.ethereum.org/EIPS/eip-1822
    "ERC-1822": [
        "proxiableUUID()",
    ],
}

def compile_project(sources: dict[str, str], metadata: dict) -> dict:
    switch_result = switch_solc_version(metadata.get("compiler_version", ""))
    if not switch_result["success"]:
        return {}
    
    standard_json = build_standard_json(sources, metadata)
    standard_json["settings"]["outputSelection"] = {"*": {"": ["ast"], "*": ["abi"]}}

    try:
        process = subprocess.run(
            ["solc", "--standard-json"],
            input=json.dumps(standard_json),
            capture_output=True,
            text=True,
            timeout=COMPILE_TIMEOUT,
        )
        return json.loads(process.stdout)
    except (subprocess.TimeoutExpired, FileNotFoundError, json.JSONDecodeError):
        return {}

def walk(node):
    if isinstance(node, dict):
        yield node
        for value in node.values():
            yield from walk(value)
    elif isinstance(node, list):
        for item in node:
            yield from walk(item)

def is_delegatecall(node: dict) -> bool:
    if node.get("nodeType") == "MemberAccess":
        return node.get("memberName") == "delegatecall"
    if node.get("nodeType") == "YulFunctionCall":
        return node["functionName"]["name"] == "delegatecall"
    return False

# https://docs.openzeppelin.com/contracts/5.x/api/proxy#Proxy
def fallback_delegates(chain: list[dict]) -> bool:
    functions: dict[str, list[dict]] = {}
    pending = []
    for contract in chain:
        for member in contract.get("nodes", []):
            if member.get("nodeType") != "FunctionDefinition":
                continue
            if member.get("kind") == "fallback":
                pending.append(member)
            elif member.get("name"):
                if member["name"] not in functions:
                    functions[member["name"]] = []
                functions[member["name"]].append(member)

    visited: set[str] = set()
    while pending:
        function = pending.pop()
        for node in walk(function):
            if is_delegatecall(node):
                return True
            if node.get("nodeType") != "Identifier":
                continue
            name = node.get("name")
            if name in functions and name not in visited:
                visited.add(name)
                pending.extend(functions[name])
    return False

def detect_standards(main: dict, abi: list[dict], contracts: dict[int, dict]) -> list[str]:
    signatures: set[str] = set()
    for entry in abi:
        if entry.get("type") != "function":
            continue
        input_types = []
        for item in entry["inputs"]:
            input_types.append(item["type"])
        signatures.add(f"{entry['name']}({','.join(input_types)})")

    found = []
    for standard, functions in STANDARDS.items():
        if set(functions) <= signatures:
            found.append(standard)

    chain = []
    for base_id in main["linearizedBaseContracts"]:
        chain.append(contracts[base_id])
    if fallback_delegates(chain):
        found.append("Proxy")
    return found

if __name__ == "__main__":
    projects = {}
    compile_failed = []
    main_not_found = []
    main_ambiguous = []
    total_scanned = 0

    for d in sorted(EMPIRICAL_DATASET_DIR.iterdir()):
        if not (d / "metadata.json").exists():
            continue
        total_scanned += 1

        metadata = json.loads((d / "metadata.json").read_text("utf-8"))
        contract_name = metadata["contract_name"].split(":")[-1]

        sources = {}
        source_lines = 0
        for f in d.rglob("*.sol"):
            text = f.read_text("utf-8", errors="replace")
            sources[f.relative_to(d).as_posix()] = text
            source_lines += len(text.splitlines())

        output = compile_project(sources, metadata)

        contracts = {}
        contract_files = {}
        for file_path, info in output.get("sources", {}).items():
            for node in info.get("ast", {}).get("nodes", []):
                if node.get("nodeType") == "ContractDefinition":
                    contracts[node["id"]] = node
                    contract_files[node["id"]] = file_path
        if not contracts:
            compile_failed.append(d.name)
            continue

        candidates = []
        for contract_id, node in contracts.items():
            if node["name"] == contract_name:
                candidates.append(contract_id)
        if not candidates:
            main_not_found.append(d.name)
            continue
        candidates.sort(key=lambda contract_id: contract_files[contract_id])

        standard_list = []
        for contract_id in candidates:
            abi = output["contracts"][contract_files[contract_id]][contract_name]["abi"]
            standard_list.append(detect_standards(contracts[contract_id], abi, contracts))
        ambiguous = False
        for standards in standard_list:
            if standards != standard_list[0]:
                ambiguous = True
        if ambiguous:
            main_ambiguous.append(d.name)
            continue

        main_id = candidates[0]
        main_file = contract_files[main_id]
        projects[d.name] = {
            "contract_name": contract_name,
            "file": main_file,
            "line": find_line_in_source(contracts[main_id]["src"], sources[main_file]),
            "standards": standard_list[0],
            "source_lines": source_lines,
            "file_count": len(sources),
        }

    report = {
        "total_scanned": total_scanned,
        "labelled": len(projects),
        "compile_failed": compile_failed,
        "main_contract_not_found": main_not_found,
        "main_contract_ambiguous": main_ambiguous,
        "projects": projects,
    }

    RESULT_FILE.parent.mkdir(parents=True, exist_ok=True)
    with open(RESULT_FILE, "w", encoding="utf-8") as f:
        json.dump(report, f, ensure_ascii=False, indent=2)