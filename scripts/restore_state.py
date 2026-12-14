import json
import urllib.request
from pathlib import Path

root = Path(__file__).resolve().parent.parent
state_file = root / "anvil-state.hex"

if not state_file.exists():
    print("State file not found.")
    raise SystemExit(1)

state = state_file.read_text().strip()

payload = {
    "jsonrpc": "2.0",
    "method": "anvil_loadState",
    "params": [state],
    "id": 1
}

request = urllib.request.Request(
    "http://127.0.0.1:8545",
    data=json.dumps(payload).encode(),
    headers={"Content-Type": "application/json"}
)

with urllib.request.urlopen(request) as response:
    result = json.loads(response.read().decode())

if result.get("result") is True:
    print("Blockchain state restored successfully!")
    print("MiniAMM address:")
    print("0x9fE46736679d2D9a65F0992F2272dE9f3c7fa6e0")
else:
    print("Restoration failed:", result)
    raise SystemExit(1)