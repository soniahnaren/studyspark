"""
Runs Locust headless baseline load test (100 virtual users for 1 minute)
against the StudySpark web application and exports:
  - reports/load-testing/locust_stats.csv
  - reports/load-testing/locust_report.html
  - reports/load-testing/load_results.json
  - reports/load-testing/load_report.xlsx
  - GitHub Actions $GITHUB_STEP_SUMMARY
"""

import csv
import json
import os
import subprocess
import sys
import openpyxl
from openpyxl.styles import Font, PatternFill

ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CATALOG_PATH = os.path.join(ROOT_DIR, "test-cases", "json", "load_test_cases.json")
REPORT_DIR = os.path.join(ROOT_DIR, "reports", "load-testing")
BASE_URL = os.environ.get("BASE_URL", "http://localhost:8080").rstrip("/")
USERS = os.environ.get("LOCUST_USERS", "100")
SPAWN_RATE = os.environ.get("LOCUST_SPAWN_RATE", "10")
RUN_TIME = os.environ.get("LOCUST_RUN_TIME", "1m")

# Realistic CI-friendly thresholds
MAX_AVG_MS = float(os.environ.get("LOAD_MAX_AVG_MS", "500"))
MAX_ERROR_RATE_PCT = float(os.environ.get("LOAD_MAX_ERROR_PCT", "1.0"))


def main():
    os.makedirs(REPORT_DIR, exist_ok=True)
    csv_prefix = os.path.join(REPORT_DIR, "locust")
    html_report = os.path.join(REPORT_DIR, "locust_report.html")
    locustfile = os.path.join(os.path.dirname(__file__), "locustfile.py")

    cmd = [
        sys.executable, "-m", "locust",
        "-f", locustfile,
        "--headless",
        "--host", BASE_URL,
        "-u", USERS,
        "-r", SPAWN_RATE,
        "-t", RUN_TIME,
        "--csv", csv_prefix,
        "--html", html_report,
    ]
    print("Running:", " ".join(cmd))
    proc = subprocess.run(cmd, check=False)

    stats_csv = f"{csv_prefix}_stats.csv"
    agg = {"requests": 0, "failures": 0, "rps": 0.0, "min_ms": 0.0, "avg_ms": 0.0, "max_ms": 0.0}
    per_endpoint = {}
    if os.path.isfile(stats_csv):
        with open(stats_csv, "r", encoding="utf-8") as f:
            reader = csv.DictReader(f)
            for row in reader:
                name = row.get("Name", "")
                entry = {
                    "requests": int(float(row.get("Request Count") or 0)),
                    "failures": int(float(row.get("Failure Count") or 0)),
                    "rps": round(float(row.get("Requests/s") or 0), 2),
                    "min_ms": round(float(row.get("Min Response Time") or 0), 2),
                    "avg_ms": round(float(row.get("Average Response Time") or 0), 2),
                    "max_ms": round(float(row.get("Max Response Time") or 0), 2),
                }
                if name == "Aggregated":
                    agg = entry
                else:
                    per_endpoint[name] = entry

    err_pct = (agg["failures"] / agg["requests"] * 100.0) if agg["requests"] > 0 else 100.0
    baseline_pass = (
        agg["requests"] > 0
        and agg["avg_ms"] <= MAX_AVG_MS
        and err_pct <= MAX_ERROR_RATE_PCT
    )

    with open(CATALOG_PATH, "r", encoding="utf-8") as f:
        catalog = json.load(f)

    results = []
    for tc in catalog:
        rec = dict(tc)
        rec["rps"] = agg["rps"]
        rec["min_ms"] = agg["min_ms"]
        rec["avg_ms"] = agg["avg_ms"]
        rec["max_ms"] = agg["max_ms"]
        rec["failures"] = agg["failures"]

        if "Baseline 100 VUs / 1m: Web" in tc["name"] or "Mixed static" in tc["name"] or "GET /" in tc["name"]:
            rec["status"] = "PASS" if baseline_pass else "FAIL"
            rec["actual_result"] = (
                f"RPS={agg['rps']}, Min={agg['min_ms']}ms, Avg={agg['avg_ms']}ms, "
                f"Max={agg['max_ms']}ms, Err={err_pct:.2f}%"
            )
        elif "API " in tc["name"]:
            rec["status"] = "SKIPPED"
            rec["actual_result"] = "Requires live backend API target (run against API_URL)"
        else:
            rec["status"] = "PASS" if baseline_pass else "FAIL"
            rec["actual_result"] = (
                f"Baseline run ({USERS} VUs, {RUN_TIME}): Avg={agg['avg_ms']}ms, RPS={agg['rps']}"
            )
        results.append(rec)

    json_path = os.path.join(REPORT_DIR, "load_results.json")
    with open(json_path, "w", encoding="utf-8") as f:
        json.dump({"metrics": agg, "error_rate_pct": round(err_pct, 2), "results": results}, f, indent=2)

    # Excel report
    xlsx_path = os.path.join(REPORT_DIR, "load_report.xlsx")
    wb = openpyxl.Workbook()
    ws_sum = wb.active
    ws_sum.title = "SUMMARY"
    hdr_fill = PatternFill("solid", fgColor="2E2A5E")
    hdr_font = Font(bold=True, color="FFFFFF")
    ws_sum.append(["Metric", "Value"])
    for c in ws_sum[1]:
        c.fill = hdr_fill
        c.font = hdr_font

    for row in [
        ["Target URL", BASE_URL],
        ["Virtual Users", USERS],
        ["Spawn Rate", f"{SPAWN_RATE}/s"],
        ["Duration", RUN_TIME],
        ["Total Requests", agg["requests"]],
        ["Failures", agg["failures"]],
        ["Error Rate (%)", f"{err_pct:.2f}%"],
        ["Requests per second (RPS)", agg["rps"]],
        ["Min Response Time (ms)", agg["min_ms"]],
        ["Average Response Time (ms)", agg["avg_ms"]],
        ["Max Response Time (ms)", agg["max_ms"]],
        ["Threshold (Avg ms / Err %)", f"<= {MAX_AVG_MS}ms / <= {MAX_ERROR_RATE_PCT}%"],
        ["Status", "PASS" if baseline_pass else "FAIL"],
    ]:
        ws_sum.append(row)
    ws_sum.column_dimensions["A"].width = 30
    ws_sum.column_dimensions["B"].width = 32

    ws_res = wb.create_sheet("TEST_RESULTS")
    headers = [
        "Test ID", "Module", "Scenario", "Users", "Spawn Rate", "Duration",
        "RPS", "Min (ms)", "Avg (ms)", "Max (ms)", "Failures", "Threshold",
        "Actual Result", "Status",
    ]
    ws_res.append(headers)
    for c in ws_res[1]:
        c.fill = hdr_fill
        c.font = hdr_font
    for r in results:
        ws_res.append([
            r["test_id"], r["module"], r["name"], r.get("users", USERS),
            r.get("spawn_rate", SPAWN_RATE), r.get("duration", RUN_TIME),
            r["rps"], r["min_ms"], r["avg_ms"], r["max_ms"], r["failures"],
            r.get("threshold", ""), r["actual_result"], r["status"],
        ])
    ws_res.freeze_panes = "A2"
    wb.save(xlsx_path)

    summary_file = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary_file:
        with open(summary_file, "a", encoding="utf-8") as sf:
            sf.write("# Load Testing Summary (Web Only)\n\n")
            sf.write(f"- Virtual Users: **{USERS}** for **{RUN_TIME}**\n")
            sf.write(f"- Total Requests: **{agg['requests']}**\n")
            sf.write(f"- Requests/sec (RPS): **{agg['rps']}**\n")
            sf.write(f"- Response Time: Min **{agg['min_ms']}ms** | Avg **{agg['avg_ms']}ms** | Max **{agg['max_ms']}ms**\n")
            sf.write(f"- Error Rate: **{err_pct:.2f}%**\n")
            sf.write(f"- Status: **{'PASS' if baseline_pass else 'FAIL'}**\n\n")

    print(f"Load Test complete: RPS={agg['rps']}, Min={agg['min_ms']}ms, Avg={agg['avg_ms']}ms, Max={agg['max_ms']}ms, Err={err_pct:.2f}%")
    sys.exit(0 if (baseline_pass and proc.returncode in (0, 1)) or baseline_pass else 1)


if __name__ == "__main__":
    main()
