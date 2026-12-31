#!/usr/bin/env python3
"""Check ALZ Bicep accelerator settings for known problems.

Reads local files only. It never contacts Azure, Azure DevOps or GitHub,
and never prints a secret's value.

  preflight.py --config <folder with inputs.yaml> [--draft]
  preflight.py --repo <clone of the generated repo>

Exit code: 0 no failures, 1 at least one FAIL, 2 files not found.
"""
import argparse
import re
import sys
from collections import defaultdict
from pathlib import Path

TESTED = {"starter_module_version": "v2.6.0", "bootstrap_module_version": "v7.3.4"}
GUID = re.compile(r"^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$", re.I)
SECRET = re.compile(r"gh[pousr]_\w{20,}|github_pat_\w{20,}|\b[a-z0-9]{52}\b|\b[A-Za-z0-9]{84}\b")
results = []


def add(level, text):
    results.append((level, text))


def read_yaml(path):
    """Read simple 'key: value' YAML, with one level of nesting as 'parent.key'."""
    data, parent = {}, ""
    for line in path.read_text().splitlines():
        m = re.match(r"^(\s*)([\w-]+):\s*(.*)$", line)
        if not m:
            continue
        indent, key, value = m.groups()
        q = re.match(r"""^(["'])(.*?)\1""", value)
        value = q.group(2) if q else re.sub(r"(^|\s)#.*$", "", value).strip()
        if indent:
            data[f"{parent}.{key}"] = value
        else:
            parent = key
            data[key] = value
    return data


def check_config(folder, draft=False):
    inputs = next((folder / n for n in ("inputs.yaml", "inputs.yml") if (folder / n).exists()), None)
    if not inputs:
        print(f"No inputs.yaml in {folder}")
        return False
    d = read_yaml(inputs)
    truthy = lambda k, default: d.get(k, default).lower() == "true"

    for f in sorted(folder.glob("*.y*ml")):
        for n, line in enumerate(f.read_text().splitlines(), 1):
            if SECRET.search(line):
                add("FAIL", f"{f.name}:{n} looks like it holds a token. Remove it and revoke that token.")
    for k, v in d.items():
        if "access_token" in k and v and not v.startswith("<"):
            add("FAIL", f"{k} is set in {inputs.name}. Type tokens at a hidden prompt instead, and revoke this one.")
        elif re.search(r"<[^>]+>", v):
            add("TODO" if draft else "FAIL", f"{k} still has a placeholder.")

    if d.get("iac_type") != "bicep":
        add("FAIL", "iac_type isn't bicep. This skill covers only the Bicep accelerator.")
    for k, v in TESTED.items():
        if d.get(k, "latest") != v:
            add("WARN", f"{k} is {d.get(k) or 'not pinned'}. Findings here were tested on {v}.")

    subs = {k.split(".")[1]: v for k, v in d.items() if k.startswith("subscription_ids.") and v}
    for role in ("management", "connectivity"):
        value = subs.get(role, "")
        if draft and value.startswith("<"):
            continue
        if not GUID.match(value):
            add("FAIL", f"The {role} subscription ID is missing or not valid.")
    moves = truthy("move_subscriptions_to_target_management_group", "true")
    if len(subs) > len({v.lower() for v in subs.values()}):
        if moves:
            add("FAIL", "One subscription has several roles, and subscription moves are on (the default). "
                        "Set move_subscriptions_to_target_management_group to false, then move the "
                        "subscription under the new root group yourself before running a pipeline.")
        add("WARN", "One subscription has several roles, so the generated files will place it in more than "
                    "one group. Run this with --repo before any deployment.")
    elif moves:
        add("WARN", "The bootstrap will move your platform subscriptions into its management groups. "
                    "Their resources then inherit the new policies.")

    if "azuredevops" in d.get("bootstrap_module_name", ""):
        project = d.get("azure_devops_project_name", "")
        repo = d.get("resource_names.version_control_system_repository") or \
            f"{d.get('service_name', 'alz')}-{d.get('environment_name', 'mgmt')}"
        if project.startswith("<"):
            add("WARN", f"Choose a project name other than '{repo}', which the main repo will use.")
        elif project and project.lower() == repo.lower() and truthy("azure_devops_create_project", "true"):
            add("FAIL", "The new project and the main repo have the same name. Azure DevOps already creates "
                        "a repo with the project's name. Set resource_names.version_control_system_repository.")
        if not truthy("use_self_hosted_agents", "true"):
            add("WARN", "Microsoft-hosted agents: confirm the organization has a hosted job for private projects. A new one can take a while to work.")
    elif "github" in d.get("bootstrap_module_name", ""):
        add("WARN", "GitHub: confirm the organization's plan. On Free, the repos are public and show your IDs. "
                    "Required reviewers on private repos aren't available on Free, Pro or Team.")
    if d.get("apply_approvers", "").replace(" ", "") in ("", "[]"):
        add("WARN", "No approver is set, so deployments may run without a review.")

    platform = folder / "platform-landing-zone.yaml"
    if platform.exists() or "network_type" in d:
        network = (read_yaml(platform) if platform.exists() else d).get("network_type", "")
        if network != "none":
            add("WARN", f"network_type is {network or 'not set'}. Check for a firewall, gateways, Bastion and a "
                        "DDoS plan, which cost money while idle.")
    else:
        add("WARN", "platform-landing-zone.yaml wasn't found, so networking wasn't checked.")
    return True


def check_repo(folder):
    core = folder / "templates/core"
    groups = core / "governance/mgmt-groups"
    if not groups.is_dir():
        print(f"No templates/core/governance/mgmt-groups in {folder}")
        return False
    code = lambda p: re.sub(r"(?m)^\s*//.*$", "", p.read_text())
    placed = defaultdict(list)
    for f in sorted((folder / "templates").rglob("*.bicepparam")):
        s = code(f)
        rel = f.relative_to(folder)
        if "{{" in s:
            add("FAIL", f"{rel} still has an unfilled placeholder.")
        for block in re.findall(r"subscriptionsToPlaceInManagementGroup:\s*\[(.*?)\]", s, re.S):
            for sub in re.findall(r"'([^']+)'", block):
                placed[sub.lower()].append(f.parent.name)
    for places in placed.values():
        if len(places) > 1:
            add("FAIL", f"One subscription is placed in {len(places)} groups: {', '.join(places)}. "
                        "It can only be in one.")
        else:
            add("WARN", f"A deployment will move a subscription into {places[0]}. Confirm that's intended.")

    def excluded(name):
        f = groups / name / "main.bicepparam"
        m = re.search(r"managementGroupExcludedPolicyAssignments:\s*\[(.*?)\]", code(f), re.S) if f.exists() else None
        return m.group(1) if m else ""

    root = groups / "int-root/main.bicepparam"
    if root.exists() and re.search(r"yourcompany\.com", code(root)):
        active = [p for p in ("Deploy-MDFC-Config-H224", "Deploy-SvcHealth-BuiltIn") if p not in excluded("int-root")]
        if active:
            add("FAIL", f"Placeholder email addresses are still used by {', '.join(active)}. "
                        "Set real ones or leave the policies out.")
    for policy, why in (("Enable-DDoS-VNET", "needs a DDoS plan, which is expensive"),
                        ("Deploy-VM-Backup", "backs up VMs automatically, which costs money")):
        if policy not in excluded("landingzones"):
            add("WARN", f"{policy} is assigned to landing zones: it {why}.")

    logging, params = core / "logging/main.bicep", core / "logging/main.bicepparam"
    if logging.exists() and "forceCmkForQuery" not in code(logging):
        add("WARN", "forceCmkForQuery isn't set, so saved queries may need a linked storage account.")
    if params.exists() and re.search(r"DailyQuotaGb\s*=\s*null", code(params)):
        add("WARN", "The workspace has no daily cap.")
    return True


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--config", type=Path)
    ap.add_argument("--repo", type=Path)
    ap.add_argument("--draft", action="store_true", help="list placeholders instead of failing on them")
    a = ap.parse_args()
    if not (a.config or a.repo):
        ap.error("give --config, --repo or both")
    ok = [check_config(a.config, a.draft)] if a.config else []
    ok += [check_repo(a.repo)] if a.repo else []
    for level in ("FAIL", "WARN", "TODO"):
        for lv, text in results:
            if lv == level:
                print(f"{lv}  {text}")
    fails = sum(lv == "FAIL" for lv, _ in results)
    warns = sum(lv == "WARN" for lv, _ in results)
    todo = f", {len(results) - fails - warns} placeholders to fill" if a.draft else ""
    print(f"{fails} failed, {warns} warnings{todo}. Only known problems are checked.")
    return 2 if not all(ok) else int(fails > 0)


if __name__ == "__main__":
    sys.exit(main())
