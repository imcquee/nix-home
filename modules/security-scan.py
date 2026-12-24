"""Summarise vulnxscan + gitleaks reports and list what is new since last time.

usage: security-scan.py <vulns.csv> <leaks.json> <seen.json> <min-severity>
The last line of output is always the one-line summary of new findings.
"""

import csv
import json
import os
import sys

vulns_path, leaks_path, seen_path, min_severity = sys.argv[1:]
min_severity = float(min_severity)


def score(row):
    # Findings without a score are kept, so they can't be missed silently
    try:
        return float(row["severity"])
    except ValueError:
        return None


with open(vulns_path) as f:
    rows = list(csv.DictReader(f))
with open(leaks_path) as f:
    leaks = json.load(f)

seen = set()
if os.path.exists(seen_path):
    with open(seen_path) as f:
        seen = set(json.load(f))

# All severities are remembered, so changing the threshold doesn't make old findings "new"
vuln_key = lambda r: f"{r['vuln_id']} {r['package']}"
leak_key = lambda l: f"leak {l['Fingerprint']}"
relevant = [r for r in rows if score(r) is None or score(r) >= min_severity]

packages = {}
for r in relevant:
    p = packages.setdefault(r["package"], {"versions": set(), "ids": set(), "new": set(), "max": 0})
    p["versions"].add(r["version_local"])
    p["ids"].add(r["vuln_id"])
    p["max"] = max(p["max"], score(r) or 0)
    if vuln_key(r) not in seen:
        p["new"].add(r["vuln_id"])

print(f"\n{'PACKAGE':<28}{'WORST':>6}{'CVES':>6}{'NEW':>5}  VERSIONS")
for name, p in sorted(packages.items(), key=lambda kv: (-kv[1]["max"], -len(kv[1]["ids"]))):
    print(f"{name:<28}{p['max'] or '?':>6}{len(p['ids']):>6}{len(p['new']):>5}  {', '.join(sorted(p['versions']))}")

for l in leaks:
    print(f"\nSECRET {l['RuleID']}: {l['File']}:{l['StartLine']} in commit {l['Commit'][:12]}")

new_vulns = {vuln_key(r) for r in relevant} - seen
new_leaks = {leak_key(l) for l in leaks} - seen

with open(seen_path, "w") as f:
    json.dump(sorted({vuln_key(r) for r in rows} | {leak_key(l) for l in leaks}), f)

print()
if new_vulns or new_leaks:
    print(f"New: {len(new_vulns)} vulnerabilities, {len(new_leaks)} secrets")
else:
    print("No new findings")
