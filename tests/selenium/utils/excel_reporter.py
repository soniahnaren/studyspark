import os
import json
from datetime import datetime
import openpyxl
from openpyxl.styles import Font, PatternFill, Alignment


STATUS_FILLS = {
    "PASS": PatternFill("solid", fgColor="D4EDDA"),
    "FAIL": PatternFill("solid", fgColor="F8D7DA"),
    "SKIPPED": PatternFill("solid", fgColor="FFF3CD"),
    "BLOCKED": PatternFill("solid", fgColor="FFE5D0"),
    "PENDING": PatternFill("solid", fgColor="E2E3E5"),
}


def save_results_excel_and_json(results, report_dir, suite_title, json_name, xlsx_name):
    os.makedirs(report_dir, exist_ok=True)
    json_path = os.path.join(report_dir, json_name)
    xlsx_path = os.path.join(report_dir, xlsx_name)

    with open(json_path, "w", encoding="utf-8") as f:
        json.dump(results, f, indent=2)

    wb = openpyxl.Workbook()
    ws_sum = wb.active
    ws_sum.title = "SUMMARY"
    hdr_fill = PatternFill("solid", fgColor="2E2A5E")
    hdr_font = Font(bold=True, color="FFFFFF")

    total = len(results)
    passed = sum(1 for r in results if r["status"] == "PASS")
    failed = sum(1 for r in results if r["status"] == "FAIL")
    skipped = sum(1 for r in results if r["status"] == "SKIPPED")
    blocked = sum(1 for r in results if r["status"] == "BLOCKED")
    exec_total = passed + failed
    pct = f"{(passed / exec_total * 100):.2f}%" if exec_total else "0.00%"
    readiness = "READY" if failed == 0 and passed > 0 else "NOT READY"

    ws_sum.append(["Metric", "Value"])
    for cell in ws_sum[1]:
        cell.fill = hdr_fill
        cell.font = hdr_font

    for row in [
        ["Suite", suite_title],
        ["Total Tests", total],
        ["Passed", passed],
        ["Failed", failed],
        ["Skipped", skipped],
        ["Blocked", blocked],
        ["Pass Percentage", pct],
        ["Environment", os.environ.get("TEST_ENV", "CI")],
        ["Build / Commit", os.environ.get("GITHUB_SHA", "local")],
        ["Timestamp", datetime.utcnow().isoformat() + "Z"],
        ["Deployment Readiness", readiness],
    ]:
        ws_sum.append(row)

    ws_sum.column_dimensions["A"].width = 28
    ws_sum.column_dimensions["B"].width = 36

    ws_res = wb.create_sheet("TEST_RESULTS")
    headers = [
        "Test ID", "Test Category", "Module", "Test Name", "Objective",
        "Preconditions", "Steps", "Test Data", "Expected Result",
        "Actual Result", "Status", "Priority", "Severity",
        "Execution Time", "Error/Failure Message", "Screenshot/Artifact",
        "Remarks", "Automation Status",
    ]
    ws_res.append(headers)
    for cell in ws_res[1]:
        cell.fill = hdr_fill
        cell.font = hdr_font
        cell.alignment = Alignment(horizontal="center", vertical="center")

    for r in results:
        row_vals = [
            r.get("test_id", ""), r.get("category", ""), r.get("module", ""),
            r.get("name", ""), r.get("objective", ""), r.get("preconditions", ""),
            r.get("steps", ""), r.get("test_data", ""), r.get("expected_result", ""),
            r.get("actual_result", ""), r.get("status", "PENDING"),
            r.get("priority", ""), r.get("severity", ""),
            r.get("execution_time", ""), r.get("error_message", ""),
            r.get("artifact", ""), r.get("remarks", ""),
            r.get("automation_status", "Automated"),
        ]
        ws_res.append(row_vals)
        status_cell = ws_res.cell(row=ws_res.max_row, column=11)
        status_cell.fill = STATUS_FILLS.get(r.get("status", "PENDING"), STATUS_FILLS["PENDING"])
        status_cell.font = Font(bold=True)

    ws_res.freeze_panes = "A2"
    wb.save(xlsx_path)

    # Write GitHub Step Summary if running in Actions
    summary_file = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary_file:
        with open(summary_file, "a", encoding="utf-8") as sf:
            sf.write(f"# {suite_title} Summary\n\n")
            sf.write(f"- Total Tests: **{total}**\n")
            sf.write(f"- Passed: **{passed}**\n")
            sf.write(f"- Failed: **{failed}**\n")
            sf.write(f"- Skipped: **{skipped}**\n")
            sf.write(f"- Pass Rate: **{pct}**\n")
            sf.write(f"- Deployment Readiness: **{readiness}**\n\n")

    return json_path, xlsx_path
