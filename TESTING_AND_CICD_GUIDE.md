# StudySpark Automated Testing & CI/CD Guide

This guide documents the additive QA automation, Excel reporting, and GitHub Actions CI/CD pipeline built around your existing **StudySpark** project — with **zero modifications** to `studyspark_app/` or `studyspark_backend/`.

## Existing Project Inventory
- **Frontend (Web + Android):** `studyspark_app/` (Flutter 3, Dart `^3.14.4`, 13 routes/screens)
  - Web build output: `studyspark_app/build/web/` (`<base href="/">`)
  - Android APK: `app-release.apk` (`com.example.studyspark`, `.MainActivity`)
- **Backend API:** `studyspark_backend/app.py` (Flask 3.0.3, SQLAlchemy, MySQL/PyMySQL, 31 REST route handlers across 9 models)

## Pipeline Architecture (`.github/workflows/deploy.yml`)
1. **Parallel Testing Jobs:**
   - `selenium-tests` — 360 unique web test cases (headless Chrome)
   - `appium-tests` — 360 unique mobile test cases (`app-release.apk`, Android UIAutomator2)
   - `load-tests` — 360 unique web load cases, baseline **100 virtual users for 1 minute** (Locust: RPS, Min/Avg/Max ms, error rate)
   - `dast-security-tests` — 360 unique web security cases (OWASP ZAP config + safe non-destructive probes)
2. **Bundle Reports (`bundle-reports`):** Runs only after all 4 jobs pass. Merges reports into `reports/FINAL_TEST_SUMMARY.xlsx` and `reports/FINAL_TEST_SUMMARY.html`.
3. **Deploy (`deploy`):** Runs only after `bundle-reports` passes. Deploys **only** `studyspark_app/build/web` to GitHub Pages (never the APK).

## Test Case Catalogs (1,440 Unique Cases Total)
- `test-cases/appium_test_cases.xlsx` (360 unique cases)
- `test-cases/selenium_test_cases.xlsx` (360 unique cases)
- `test-cases/load_test_cases.xlsx` (360 unique cases)
- `test-cases/dast_test_cases.xlsx` (360 unique cases)
- Machine-readable exports: `test-cases/json/` and `test-cases/csv/`

## Running Locally

### 1. Regenerate Test Case Catalogs & Excel Workbooks (Node.js)
```powershell
cd tests
npm install
npm run generate:cases
npm run generate:excel
```

### 2. Run Node.js Selenium Web E2E Tests
```powershell
cd tests/selenium/nodejs
npm install
$env:BASE_URL="http://localhost:8080"
npm test
```

### 3. Run Python Selenium / Appium / Load / DAST Suites (requires Python 3.11+)
```powershell
# Selenium Web
pip install -r tests/selenium/requirements.txt
python tests/selenium/test_selenium.py

# Appium Mobile (requires Appium server + Android emulator for live UI tests)
pip install -r tests/appium/requirements.txt
python tests/appium/test_appium.py

# Load Testing (Web ONLY — 100 VUs for 1 minute)
pip install -r tests/load/requirements.txt
python tests/load/run_load_test.py

# DAST Security (Web ONLY — local test server only)
pip install -r tests/dast/requirements.txt
python tests/dast/run_dast.py
```

### 4. GitHub Pages Setup
1. Push this repository to GitHub (branch: `main`).
2. Go to **Settings → Pages → Build and deployment → Source: GitHub Actions**.
3. The workflow runs automatically on push to `main`.
