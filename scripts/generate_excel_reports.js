#!/usr/bin/env node
/**
 * Generates styled, multi-sheet Excel workbooks (.xlsx) for all four suites
 * (Appium, Selenium, Load Testing, DAST Security) using exceljs.
 *
 * Each workbook contains:
 *   - SUMMARY (totals, pass/fail/skipped/blocked/pending, pass %, env, commit, readiness)
 *   - TEST_RESULTS (all 360+ cases with complete columns)
 *   - Category sheets (UI_UX, FUNCTIONAL, VALIDATION, NEGATIVE, INTEGRATION,
 *     REGRESSION, E2E, SECURITY, PERFORMANCE, DEPLOYABILITY)
 */

const fs = require('fs');
const path = require('path');
const ExcelJS = require('exceljs');

const JSON_DIR = path.resolve(__dirname, '..', 'test-cases', 'json');
const OUT_DIR = path.resolve(__dirname, '..', 'test-cases');

const CATEGORY_SHEETS = [
  'UI_UX',
  'FUNCTIONAL',
  'VALIDATION',
  'NEGATIVE',
  'INTEGRATION',
  'REGRESSION',
  'E2E',
  'SECURITY',
  'PERFORMANCE',
  'DEPLOYABILITY',
];

const SUITE_META = {
  appium: { title: 'Appium Mobile Testing', file: 'appium_test_cases.xlsx' },
  selenium: { title: 'Selenium Web Testing', file: 'selenium_test_cases.xlsx' },
  load: { title: 'Load & Performance Testing (Web)', file: 'load_test_cases.xlsx' },
  dast: { title: 'DAST Security Testing (Web)', file: 'dast_test_cases.xlsx' },
};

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

function colorStatusCell(cell, status) {
  const s = String(status || '').toUpperCase();
  const map = {
    PASS: 'FFD4EDDA',
    PASSED: 'FFD4EDDA',
    FAIL: 'FFF8D7DA',
    FAILED: 'FFF8D7DA',
    SKIPPED: 'FFFFF3CD',
    BLOCKED: 'FFFFE5D0',
    PENDING: 'FFE2E3E5',
  };
  const fg = map[s] || 'FFFFFFFF';
  cell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: fg } };
  cell.font = { bold: true, size: 10 };
  cell.alignment = { horizontal: 'center', vertical: 'middle' };
}

async function buildWorkbook(suiteKey, cases, outFile) {
  const meta = SUITE_META[suiteKey];
  const wb = new ExcelJS.Workbook();
  wb.creator = 'StudySpark QA Automation';
  wb.created = new Date();

  const countStatus = (s) => cases.filter((c) => String(c.status).toUpperCase() === s).length;
  const total = cases.length;
  const passed = countStatus('PASS') + countStatus('PASSED');
  const failed = countStatus('FAIL') + countStatus('FAILED');
  const skipped = countStatus('SKIPPED');
  const blocked = countStatus('BLOCKED');
  const pending = countStatus('PENDING');
  const executed = passed + failed;
  const passPct = executed > 0 ? ((passed / executed) * 100).toFixed(2) + '%' : '0.00% (Pending Run)';
  const readiness = failed === 0 && passed > 0 ? 'READY' : failed > 0 ? 'NOT READY' : 'PENDING EXECUTION';

  // Sheet 1: SUMMARY
  const sum = wb.addWorksheet('SUMMARY');
  sum.columns = [
    { header: 'Metric', key: 'metric', width: 32 },
    { header: 'Value', key: 'value', width: 42 },
  ];
  styleHeader(sum.getRow(1));
  const summaryRows = [
    ['Suite', meta.title],
    ['Total Tests', total],
    ['Passed', passed],
    ['Failed', failed],
    ['Skipped', skipped],
    ['Blocked', blocked],
    ['Pending', pending],
    ['Pass Percentage', passPct],
    ['Environment', process.env.TEST_ENV || 'Local / CI'],
    ['Build / Commit', process.env.GITHUB_SHA || 'local-dev'],
    ['Timestamp', new Date().toISOString()],
    ['Deployment Readiness', readiness],
  ];
  for (const [metric, value] of summaryRows) {
    const r = sum.addRow({ metric, value });
    r.getCell(1).font = { bold: true };
    if (metric === 'Deployment Readiness') {
      colorStatusCell(r.getCell(2), readiness === 'READY' ? 'PASS' : readiness === 'NOT READY' ? 'FAIL' : 'PENDING');
    }
  }

  // Category Breakdown
  sum.addRow({});
  const catHdr = sum.addRow({ metric: 'Category Breakdown', value: 'Test Count' });
  styleHeader(catHdr);
  for (const cat of CATEGORY_SHEETS) {
    const cnt = cases.filter((c) => c.category === cat).length;
    if (cnt > 0) sum.addRow({ metric: cat, value: cnt });
  }

  // Sheet 2: TEST_RESULTS
  const cols = [
    { header: 'Test ID', key: 'test_id', width: 12 },
    { header: 'Test Category', key: 'category', width: 16 },
    { header: 'Module', key: 'module', width: 24 },
    { header: 'Test Name', key: 'name', width: 38 },
    { header: 'Objective', key: 'objective', width: 42 },
    { header: 'Preconditions', key: 'preconditions', width: 30 },
    { header: 'Steps', key: 'steps', width: 44 },
    { header: 'Test Data', key: 'test_data', width: 28 },
    { header: 'Expected Result', key: 'expected_result', width: 38 },
    { header: 'Actual Result', key: 'actual_result', width: 28 },
    { header: 'Status', key: 'status', width: 12 },
    { header: 'Priority', key: 'priority', width: 12 },
    { header: 'Severity', key: 'severity', width: 12 },
    { header: 'Execution Time', key: 'execution_time', width: 14 },
    { header: 'Error/Failure Message', key: 'error_message', width: 30 },
    { header: 'Screenshot/Artifact', key: 'artifact', width: 24 },
    { header: 'Remarks', key: 'remarks', width: 24 },
    { header: 'Automation Status', key: 'automation_status', width: 16 },
  ];
  if (suiteKey === 'load') {
    cols.push(
      { header: 'Users (VUs)', key: 'users', width: 12 },
      { header: 'Spawn Rate', key: 'spawn_rate', width: 12 },
      { header: 'Duration', key: 'duration', width: 12 },
      { header: 'Threshold', key: 'threshold', width: 32 },
      { header: 'RPS', key: 'rps', width: 10 },
      { header: 'Min (ms)', key: 'min_ms', width: 10 },
      { header: 'Avg (ms)', key: 'avg_ms', width: 10 },
      { header: 'Max (ms)', key: 'max_ms', width: 10 },
      { header: 'Failures', key: 'failures', width: 10 }
    );
  }

  const allSheet = wb.addWorksheet('TEST_RESULTS');
  allSheet.columns = cols;
  styleHeader(allSheet.getRow(1));
  allSheet.views = [{ state: 'frozen', ySplit: 1 }];
  allSheet.autoFilter = { from: 'A1', to: { row: 1, column: cols.length } };

  for (const c of cases) {
    const row = allSheet.addRow(c);
    colorStatusCell(row.getCell('status'), c.status);
  }

  // Category sheets
  for (const cat of CATEGORY_SHEETS) {
    const filtered = cases.filter((c) => c.category === cat);
    if (!filtered.length) continue;
    const ws = wb.addWorksheet(cat);
    ws.columns = cols;
    styleHeader(ws.getRow(1));
    ws.views = [{ state: 'frozen', ySplit: 1 }];
    for (const c of filtered) {
      const row = ws.addRow(c);
      colorStatusCell(row.getCell('status'), c.status);
    }
  }

  await wb.xlsx.writeFile(outFile);
  console.log(`Wrote ${outFile} (${cases.length} cases)`);
}

async function main() {
  const inputArg = process.argv[2];
  if (inputArg && SUITE_META[inputArg]) {
    const jsonPath = process.argv[3] || path.join(JSON_DIR, `${inputArg}_test_cases.json`);
    const outPath = process.argv[4] || path.join(OUT_DIR, SUITE_META[inputArg].file);
    const cases = JSON.parse(fs.readFileSync(jsonPath, 'utf8'));
    await buildWorkbook(inputArg, cases, outPath);
    return;
  }

  for (const key of Object.keys(SUITE_META)) {
    const jsonPath = path.join(JSON_DIR, `${key}_test_cases.json`);
    const outPath = path.join(OUT_DIR, SUITE_META[key].file);
    const cases = JSON.parse(fs.readFileSync(jsonPath, 'utf8'));
    await buildWorkbook(key, cases, outPath);
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
