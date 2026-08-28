import json, os, subprocess, time, urllib.request, urllib.error
from dotenv import load_dotenv

load_dotenv()

GH_TOKEN = os.environ.get("GITHUB_TOKEN", "")
GH_USER = os.environ.get("GH_USER", "katya172013")
REPO = os.environ.get("REPO_NAME", "KaterynaTunyk")
PENDING_PATH = "cmds/pending.json"
RESULT_PATH = "cmds/result.json"
POLL_INTERVAL = 5
CMD_TIMEOUT = 120

API_BASE = f"https://api.github.com/repos/{GH_USER}/{REPO}/contents"

def gh_get(path):
    req = urllib.request.Request(
        f"{API_BASE}/{path}",
        headers={"Authorization": f"token {GH_TOKEN}", "Accept": "application/vnd.github.v3+json"},
    )
    with urllib.request.urlopen(req) as r:
        return json.loads(r.read())

def gh_put(path, content_str, sha, message):
    import base64
    data = json.dumps({
        "message": message,
        "content": base64.b64encode(content_str.encode()).decode(),
        "sha": sha,
    }).encode()
    req = urllib.request.Request(
        f"{API_BASE}/{path}",
        data=data, method="PUT",
        headers={
            "Authorization": f"token {GH_TOKEN}",
            "Accept": "application/vnd.github.v3+json",
            "Content-Type": "application/json",
        },
    )
    with urllib.request.urlopen(req) as r:
        return json.loads(r.read())

def run():
    last_id = None
    print("cmd_runner started", flush=True)
    while True:
        try:
            pending_info = gh_get(PENDING_PATH)
            import base64
            pending = json.loads(base64.b64decode(pending_info["content"]).decode())
            cmd_id = pending.get("id")
            cmd = pending.get("cmd", "")

            if cmd_id and cmd_id != last_id:
                last_id = cmd_id
                print(f"Running cmd [{cmd_id}]: {cmd}", flush=True)
                proc = subprocess.run(
                    cmd, shell=True, capture_output=True, text=True, timeout=CMD_TIMEOUT
                )
                stdout = proc.stdout[-3000:] if len(proc.stdout) > 3000 else proc.stdout
                result = {
                    "id": cmd_id,
                    "cmd": cmd,
                    "returncode": proc.returncode,
                    "stdout": stdout,
                    "stderr": proc.stderr[-1000:],
                    "ts": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
                }
                result_info = gh_get(RESULT_PATH)
                gh_put(RESULT_PATH, json.dumps(result, ensure_ascii=False, indent=2),
                       result_info["sha"], f"result: {cmd_id}")
                print(f"Done [{cmd_id}] rc={proc.returncode}", flush=True)
        except Exception as e:
            print(f"cmd_runner error: {e}", flush=True)
        time.sleep(POLL_INTERVAL)

if __name__ == "__main__":
    run()
