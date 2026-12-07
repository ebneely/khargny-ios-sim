"""Print one finished Maestro flow's steps for the PUBLIC log, or a summary table of all flows.
   flow_steps.py <commands.json>         steps of one flow
   flow_steps.py --summary <run dir>     markdown table (for $GITHUB_STEP_SUMMARY)
Never prints typed text or env values: inputText is always ***, and every env value (email, password, phone) is replaced by ***."""
import json, sys, glob, os
sys.stdout.reconfigure(encoding="utf-8")  # Arabic step text

SKIP = {"defineVariablesCommand", "applyConfigurationCommand", "runFlowCommand"}

def load(path):
    rows = json.load(open(path, encoding="utf-8"))
    secrets = []
    for r in rows:
        env = r.get("command", {}).get("defineVariablesCommand", {}).get("env", {})
        secrets += [str(v) for k, v in env.items() if v and not k.startswith("MAESTRO_") and len(str(v)) >= 4]
    return rows, secrets

def mask(text, secrets):
    for s in secrets:
        text = text.replace(s, "***")
    return text

def describe(cmd):
    kind, body = next(iter(cmd.items()))
    if kind == "inputTextCommand" or kind.startswith("inputRandom"):
        return "type ***"
    sel = body.get("selector") or body.get("condition") or {}
    if isinstance(sel, dict) and len(sel) == 1 and isinstance(next(iter(sel.values())), dict):
        sel = next(iter(sel.values()))  # condition: {visible: {...}}
    target = ""
    if isinstance(sel, dict):
        target = sel.get("textRegex") or sel.get("idRegex") or sel.get("text") or ""
    name = kind.replace("Command", "").replace("OnElement", "")
    return f'{name} "{target}"' if target else name

def steps(path):
    rows, secrets = load(path)
    out, failed = [], None
    for r in rows:
        cmd, meta = r.get("command", {}), r.get("metadata", {})
        if not cmd or next(iter(cmd)) in SKIP:
            continue
        status = meta.get("status", "?")
        line = f'  {status:<9} {meta.get("duration", 0) / 1000:6.1f}s  {"  " * meta.get("depth", 0)}{describe(cmd)}'
        out.append(mask(line, secrets))
        if status == "FAILED" and failed is None:
            err = (meta.get("error") or {}).get("message", "")
            failed = mask(f"{describe(cmd)}: {err}"[:300], secrets)
    return out, failed

if sys.argv[1] == "--summary":
    print("| Flow | Result | Steps | Failed at |\n|---|---|---|---|")
    for path in sorted(glob.glob(os.path.join(sys.argv[2], "*", "*", "commands.json"))):
        out, failed = steps(path)
        name = os.path.basename(os.path.dirname(path))
        print(f"| {name} | {'FAILED' if failed else 'passed'} | {len(out)} | {(failed or '').replace('|', '/')} |")
else:
    out, failed = steps(sys.argv[1])
    print("\n".join(out))
    if failed:
        print(f"  FAILED AT: {failed}")
