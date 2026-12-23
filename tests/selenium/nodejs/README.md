# StudySpark Selenium Web Testing (Node.js)

Runs end-to-end headless Chrome checks against the built StudySpark web app and exports an Excel analysis report (`reports/selenium/selenium_nodejs_report.xlsx`).

## Run locally

```powershell
cd tests/selenium/nodejs
npm install
$env:BASE_URL="http://localhost:8080"
npm test
```
