import os


BASE_URL = os.environ.get("BASE_URL", "http://localhost:8080").rstrip("/")
API_URL = os.environ.get("API_URL", "http://localhost:5000").rstrip("/")
BROWSER = os.environ.get("BROWSER", "chrome").lower()
HEADLESS = os.environ.get("HEADLESS", "true").lower() == "true"
IMPLICIT_WAIT = int(os.environ.get("IMPLICIT_WAIT", "5"))
EXPLICIT_WAIT = int(os.environ.get("EXPLICIT_WAIT", "15"))

ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
CATALOG_PATH = os.path.join(ROOT_DIR, "test-cases", "json", "selenium_test_cases.json")
REPORT_DIR = os.path.join(ROOT_DIR, "reports", "selenium")
SCREENSHOT_DIR = os.path.join(REPORT_DIR, "screenshots")

ROUTES = [
    "/splash",
    "/onboarding",
    "/login",
    "/signup",
    "/home",
    "/subjects",
    "/timetable",
    "/exams",
    "/attendance",
    "/pomodoro",
    "/notes",
    "/marks",
    "/profile",
]
