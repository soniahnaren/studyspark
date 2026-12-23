import os

ROOT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
APPIUM_SERVER_URL = os.environ.get("APPIUM_SERVER_URL", "http://127.0.0.1:4723")
APK_PATH = os.environ.get("APK_PATH", os.path.join(ROOT_DIR, "app-release.apk"))
APP_PACKAGE = os.environ.get("APP_PACKAGE", "com.example.studyspark")
APP_ACTIVITY = os.environ.get("APP_ACTIVITY", ".MainActivity")
DEVICE_NAME = os.environ.get("DEVICE_NAME", "Android Emulator")
PLATFORM_VERSION = os.environ.get("PLATFORM_VERSION", "")
CATALOG_PATH = os.path.join(ROOT_DIR, "test-cases", "json", "appium_test_cases.json")
REPORT_DIR = os.path.join(ROOT_DIR, "reports", "appium")
SCREENSHOT_DIR = os.path.join(REPORT_DIR, "screenshots")
