#!/usr/bin/env node
/**
 * Bundles all 4 test suite reports into a rich 6-sheet Excel workbook:
 *   reports/FINAL_TEST_SUMMARY.xlsx
 *     - FINAL_SUMMARY (Totals, Pass/Fail/Skipped, Load metrics, CI metadata)
 *     - SELENIUM_360
 *     - APPIUM_360
 *     - LOAD_360
 *     - DAST_360
 *     - ALL_1440_TESTS
 * and reports/FINAL_TEST_SUMMARY.html, plus writes $GITHUB_STEP_SUMMARY.
 */

const fs = require('fs');
const path = require('path');
const ExcelJS = require('exceljs');

const REPORTS_DIR = path.resolve(__dirname, '..', 'reports');
fs.mkdirSync(REPORTS_DIR, { recursive: true });

const SUITES = [
  { key: 'selenium', label: 'Selenium Web Tests', sheet: 'SELENIUM_360', folder: 'selenium', json: 'selenium_results.json', loadCols: false },
  { key: 'appium', label: 'Appium Mobile Tests', sheet: 'APPIUM_360', folder: 'appium', json: 'appium_results.json', loadCols: false },
  { key: 'load', label: 'Load Tests (Web Only)', sheet: 'LOAD_360', folder: 'load-testing', json: 'load_results.json', loadCols: true },
  { key: 'dast', label: 'DAST Security Tests (Web Only)', sheet: 'DAST_360', folder: 'dast-security', json: 'dast_results.json', loadCols: false },
];

function styleHeader(row) {
  row.eachCell((cell) => {
    cell.font = { bold: true, color: { argb: 'FFFFFFFF' }, size: 11 };
    cell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF2E2A5E' } };
    cell.alignment = { vertical: 'middle', horizontal: 'center', wrapText: true };
    cell.border = {
      top: { style: 'thin', color: { argb: 'FF999999' } },
      bottom: { style: 'thin', color: { argb: 'FF999999' } },
      left: { style: 'thin', color: { argb: 'FF999999' } },
      right: { style: 'thin', color: { argb: 'FF999999' } },
    };
  });
  row.height = 24;
}

function styleStatus(cell, status) {
  const s = String(status || '').toUpperCase();
  const colors = { PASS: 'FFD4EDDA', PASSED: 'FFD4EDDA', FAIL: 'FFF8D7DA', FAILED: 'FFF8D7DA', SKIPPED: 'FFFFF3CD', PENDING: 'FFE2E3E5' };
  cell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: colors[s] || 'FFFFFFFF' } };
  cell.font = { bold: true, size: 10 };
  cell.alignment = { horizontal: 'center', vertical: 'middle' };
}

function loadSuite(suite) {
  const candidates = [
    path.join(REPORTS_DIR, suite.folder, suite.json),
    path.join(REPORTS_DIR, suite.folder, 'results.json'),
  ];
  for (const f of candidates) {
    if (fs.existsSync(f)) {
      const data = JSON.parse(fs.readFileSync(f, 'utf8'));
      const list = Array.isArray(data) ? data : (data.results || data.tests || []);
      const metrics = data.metrics || null;
      const passed = list.filter((x) => ['PASS', 'PASSED'].includes(String(x.status).toUpperCase())).length;
      const failed = list.filter((x) => ['FAIL', 'FAILED'].includes(String(x.status).toUpperCase())).length;
      const skipped = list.filter((x) => ['SKIP', 'SKIPPED'].includes(String(x.status).toUpperCase())).length;
      const pending = list.filter((x) => String(x.status).toUpperCase() === 'PENDING').length;
      const exec = passed + failed;
      const passRate = exec > 0 ? ((passed / exec) * 100).toFixed(2) + '%' : '0.00%';
      const status = failed === 0 && passed > 0 ? 'PASS' : failed > 0 ? 'FAIL' : 'PENDING';
      return { list, metrics, total: list.length, passed, failed, skipped, pending, passRate, status };
    }
  }
  return { list: [], metrics: null, total: 0, passed: 0, failed: 0, skipped: 0, pending: 0, passRate: '0.00%', status: 'MISSING' };
}

function addTestSheet(wb, title, suiteLabel, list, includeLoadCols) {
  const ws = wb.addWorksheet(title);
  const cols = [
    { header: 'Suite', key: 'suite', width: 18 },
    { header: 'Test ID', key: 'test_id', width: 12 },
    { header: 'Category', key: 'category', width: 15 },
    { header: 'Module', key: 'module', width: 24 },
    { header: 'Test Name', key: 'name', width: 42 },
    { header: 'Expected Result', key: 'expected_result', width: 38 },
    { header: 'Actual Result', key: 'actual_result', width: 38 },
    { header: 'Status', key: 'status', width: 12 },
    { header: 'Priority', key: 'priority', width: 11 },
    { header: 'Severity', key: 'severity', width: 11 },
    { header: 'Execution Time', key: 'execution_time', width: 14 },
    { header: 'Error / Remarks', key: 'notes', width: 36 },
  ];
  if (includeLoadCols) {
    cols.push(
      { header: 'Users (VUs)', key: 'users', width: 11 },
      { header: 'Duration', key: 'duration', width: 11 },
      { header: 'RPS', key: 'rps', width: 10 },
      { header: 'Min (ms)', key: 'min_ms', width: 10 },
      { header: 'Avg (ms)', key: 'avg_ms', width: 10 },
      { header: 'Max (ms)', key: 'max_ms', width: 10 },
      { header: 'Failures', key: 'failures', width: 10 },
    );
  }
  ws.columns = cols;
  styleHeader(ws.getRow(1));
  ws.views = [{ state: 'frozen', ySplit: 1 }];
  ws.autoFilter = { from: 'A1', to: { row: 1, column: cols.length } };

  for (const x of list) {
    const row = ws.addRow({
      suite: x.suite || suiteLabel,
      test_id: x.test_id || '',
      category: x.category || '',
      module: x.module || '',
      name: x.name || '',
      expected_result: x.expected_result || '',
      actual_result: x.actual_result || '',
      status: x.status || 'PENDING',
      priority: x.priority || '',
      severity: x.severity || '',
      execution_time: x.execution_time || '',
      notes: [x.error_message, x.remarks].filter(Boolean).join(' | '),
      ...(includeLoadCols ? {
        users: x.users || '',
        duration: x.duration || '',
        rps: x.rps ?? '',
        min_ms: x.min_ms ?? '',
        avg_ms: x.avg_ms ?? '',
        max_ms: x.max_ms ?? '',
        failures: x.failures ?? '',
      } : {}),
    });
    styleStatus(row.getCell('status'), x.status);
  }
}

async function main() {
  const loaded = SUITES.map((s) => ({ ...s, data: loadSuite(s) }));
  const allPass = loaded.every((s) => s.data.status === 'PASS');

  const wb = new ExcelJS.Workbook();
  wb.creator = 'StudySpark QA Automation';
  wb.created = new Date();

  const sum = wb.addWorksheet('FINAL_SUMMARY');
  sum.columns = [
    { header: 'Test Suite', key: 'label', width: 32 },
    { header: 'Total', key: 'total', width: 10 },
    { header: 'Passed', key: 'passed', width: 10 },
    { header: 'Failed', key: 'failed', width: 10 },
    { header: 'Skipped', key: 'skipped', width: 10 },
    { header: 'Pass Rate (Executed)', key: 'passRate', width: 20 },
    { header: 'Status', key: 'status', width: 12 },
  ];
  styleHeader(sum.getRow(1));

  let gt = 0, gp = 0, gf = 0, gs = 0;
  for (const s of loaded) {
    gt += s.data.total; gp += s.data.passed; gf += s.data.failed; gs += s.data.skipped;
    const r = sum.addRow({ label: s.label, total: s.data.total, passed: s.data.passed, failed: s.data.failed, skipped: s.data.skipped, passRate: s.data.passRate, status: s.data.status });
    styleStatus(r.getCell('status'), s.data.status);
  }
  const ge = gp + gf;
  const gr = sum.addRow({
    label: 'OVERALL TOTAL', total: gt, passed: gp, failed: gf, skipped: gs,
    passRate: ge > 0 ? ((gp / ge) * 100).toFixed(2) + '%' : '0.00%',
    status: gf === 0 && gp > 0 ? 'PASS' : 'FAIL',
  });
  gr.eachCell((c) => { c.font = { bold: true }; });
  styleStatus(gr.getCell('status'), gf === 0 && gp > 0 ? 'PASS' : 'FAIL');

  const loadEntry = loaded.find((s) => s.key === 'load');
  if (loadEntry && loadEntry.data.metrics) {
    const m = loadEntry.data.metrics;
    sum.addRow({});
    const lh = sum.addRow({ label: 'Load Testing Metrics (100 VUs, 1 min)', total: 'Value' });
    styleHeader(lh);
    for (const [k, v] of [
      ['Total Requests', m.requests],
      ['Failed Requests', m.failures],
      ['Requests per Second (RPS)', m.rps],
      ['Min Response Time (ms)', m.min_ms],
      ['Average Response Time (ms)', m.avg_ms],
      ['Max Response Time (ms)', m.max_ms],
    ]) {
      const r = sum.addRow({ label: k, total: v });
      r.getCell(1).font = { bold: true };
    }
  }

  for (const s of loaded) {
    addTestSheet(wb, s.sheet, s.label, s.data.list, s.loadCols);
  }
  const allList = loaded.flatMap((s) => s.data.list.map((x) => ({ ...x, suite: s.label })));
  addTestSheet(wb, 'ALL_1440_TESTS', 'All', allList, true);

  await wb.xlsx.writeFile(path.join(REPORTS_DIR, 'FINAL_TEST_SUMMARY.xlsx'));

  const trs = loaded
    .map((s) => `<tr><td>${s.label}</td><td>${s.data.total}</td><td>${s.data.passed}</td><td>${s.data.failed}</td><td>${s.data.skipped}</td><td>${s.data.passRate}</td><td><strong>${s.data.status}</strong></td></tr>`)
    .join('\n');
  const html = `<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8" />
<title>StudySpark Final CI/CD Test Summary</title>
<style>
  body { font-family: system-ui, sans-serif; background: #0f0e17; color: #fffffe; padding: 32px; }
  h1 { color: #a7a9be; }
  table { border-collapse: collapse; width: 100%; max-width: 960px; margin-top: 16px; }
  th, td { border: 1px solid #2e2a5e; padding: 10px 14px; text-align: left; }
  th { background: #2e2a5e; }
  .badge { padding: 6px 12px; border-radius: 6px; display: inline-block; background: ${allPass ? '#198754' : '#dc3545'}; color: #fff; font-weight: bold; }
</style>
</head>
<body>
  <h1>StudySpark Final CI/CD Quality Summary</h1>
  <p>Overall Status: <span class="badge">${allPass ? 'PASS - READY TO DEPLOY' : 'NOT READY'}</span></p>
  <p>Generated: ${new Date().toISOString()}</p>
  <table>
    <thead><tr><th>Suite</th><th>Total</th><th>Passed</th><th>Failed</th><th>Skipped</th><th>Pass Rate</th><th>Status</th></tr></thead>
    <tbody>${trs}</tbody>
  </table>
</body>
</html>`;
  fs.writeFileSync(path.join(REPORTS_DIR, 'FINAL_TEST_SUMMARY.html'), html, 'utf8');

  const md = [
    '# Final CI/CD Quality Summary',
    '',
    '| Suite | Total | Passed | Failed | Skipped | Pass Rate | Status |',
    '|---|---:|---:|---:|---:|---:|---|',
    ...loaded.map((s) => `| ${s.label} | ${s.data.total} | ${s.data.passed} | ${s.data.failed} | ${s.data.skipped} | ${s.data.passRate} | **${s.data.status}** |`),
    '',
    `**Overall Testing Status:** ${allPass ? 'PASS' : 'PENDING / FAIL'}`,
    `**Deployment Status:** ${allPass ? 'READY' : 'BLOCKED'}`,
  ].join('\n');
  console.log(md);

  if (process.env.GITHUB_STEP_SUMMARY) {
    fs.appendFileSync(process.env.GITHUB_STEP_SUMMARY, md + '\n', 'utf8');
  }
}

main().catch((err) => { console.error(err); process.exit(1); });
