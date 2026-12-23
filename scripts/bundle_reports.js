#!/usr/bin/env node
/**
 * Bundles all 4 test suite reports into:
 *   reports/FINAL_TEST_SUMMARY.xlsx
 *   reports/FINAL_TEST_SUMMARY.html
 * and prints a Markdown summary suitable for $GITHUB_STEP_SUMMARY.
 */

const fs = require('fs');
const path = require('path');
const ExcelJS = require('exceljs');

const REPORTS_DIR = path.resolve(__dirname, '..', 'reports');
fs.mkdirSync(REPORTS_DIR, { recursive: true });

const SUITES = [
  { key: 'selenium', label: 'Selenium Web Tests', folder: 'selenium', json: 'selenium_results.json' },
  { key: 'appium', label: 'Appium Mobile Tests', folder: 'appium', json: 'appium_results.json' },
  { key: 'load', label: 'Load Tests (Web)', folder: 'load-testing', json: 'load_results.json' },
  { key: 'dast', label: 'DAST Security Tests (Web)', folder: 'dast-security', json: 'dast_results.json' },
];

function summarize(suiteDir, jsonName) {
  const candidates = [
    path.join(suiteDir, jsonName),
    path.join(suiteDir, 'results.json'),
  ];
  for (const f of candidates) {
    if (fs.existsSync(f)) {
      const data = JSON.parse(fs.readFileSync(f, 'utf8'));
      const list = Array.isArray(data) ? data : (data.results || data.tests || []);
      const passed = list.filter((x) => ['PASS', 'PASSED'].includes(String(x.status).toUpperCase())).length;
      const failed = list.filter((x) => ['FAIL', 'FAILED'].includes(String(x.status).toUpperCase())).length;
      const skipped = list.filter((x) => ['SKIP', 'SKIPPED'].includes(String(x.status).toUpperCase())).length;
      const pending = list.filter((x) => String(x.status).toUpperCase() === 'PENDING').length;
      return { total: list.length, passed, failed, skipped, pending, status: failed === 0 && passed > 0 ? 'PASS' : failed > 0 ? 'FAIL' : 'PENDING' };
    }
  }
  return { total: 0, passed: 0, failed: 0, skipped: 0, pending: 0, status: 'MISSING' };
}

async function main() {
  const rows = [];
  for (const s of SUITES) {
    const dir = path.join(REPORTS_DIR, s.folder);
    const stats = summarize(dir, s.json);
    rows.push({ label: s.label, ...stats });
  }

  const allPass = rows.every((r) => r.status === 'PASS');

  // Write Excel summary
  const wb = new ExcelJS.Workbook();
  const ws = wb.addWorksheet('FINAL_SUMMARY');
  ws.columns = [
    { header: 'Test Suite', key: 'label', width: 30 },
    { header: 'Total', key: 'total', width: 10 },
    { header: 'Passed', key: 'passed', width: 10 },
    { header: 'Failed', key: 'failed', width: 10 },
    { header: 'Skipped', key: 'skipped', width: 10 },
    { header: 'Pending', key: 'pending', width: 10 },
    { header: 'Status', key: 'status', width: 12 },
  ];
  ws.getRow(1).font = { bold: true, color: { argb: 'FFFFFFFF' } };
  ws.getRow(1).fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF2E2A5E' } };
  rows.forEach((r) => ws.addRow(r));
  await wb.xlsx.writeFile(path.join(REPORTS_DIR, 'FINAL_TEST_SUMMARY.xlsx'));

  // Write HTML summary
  const trs = rows
    .map(
      (r) => `<tr><td>${r.label}</td><td>${r.total}</td><td>${r.passed}</td><td>${r.failed}</td><td>${r.skipped}</td><td>${r.pending}</td><td><strong>${r.status}</strong></td></tr>`
    )
    .join('\n');
  const html = `<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8" />
<title>StudySpark Final CI/CD Test Summary</title>
<style>
  body { font-family: system-ui, sans-serif; background: #0f0e17; color: #fffffe; padding: 32px; }
  h1 { color: #a7a9be; }
  table { border-collapse: collapse; width: 100%; max-width: 900px; margin-top: 16px; }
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
    <thead><tr><th>Suite</th><th>Total</th><th>Passed</th><th>Failed</th><th>Skipped</th><th>Pending</th><th>Status</th></tr></thead>
    <tbody>${trs}</tbody>
  </table>
</body>
</html>`;
  fs.writeFileSync(path.join(REPORTS_DIR, 'FINAL_TEST_SUMMARY.html'), html, 'utf8');

  // Markdown summary for GitHub Actions
  const md = [
    '# Final CI/CD Quality Summary',
    '',
    '| Suite | Total | Passed | Failed | Skipped | Pending | Status |',
    '|---|---:|---:|---:|---:|---:|---|',
    ...rows.map((r) => `| ${r.label} | ${r.total} | ${r.passed} | ${r.failed} | ${r.skipped} | ${r.pending} | **${r.status}** |`),
    '',
    `**Overall Testing Status:** ${allPass ? 'PASS' : 'PENDING / FAIL'}`,
    `**Deployment Status:** ${allPass ? 'READY' : 'BLOCKED'}`,
  ].join('\n');
  console.log(md);

  if (process.env.GITHUB_STEP_SUMMARY) {
    fs.appendFileSync(process.env.GITHUB_STEP_SUMMARY, md + '\n', 'utf8');
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
