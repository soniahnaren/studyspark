import os
from selenium.webdriver.support.ui import WebDriverWait
from selenium.webdriver.support import expected_conditions as EC
from selenium.webdriver.common.by import By


class BasePage:
    def __init__(self, driver, timeout=15):
        self.driver = driver
        self.wait = WebDriverWait(driver, timeout)

    def open(self, url):
        self.driver.get(url)
        self.wait.until(lambda d: d.execute_script("return document.readyState") == "complete")

    def set_viewport(self, width, height):
        self.driver.set_window_size(width, height)

    def get_severe_console_errors(self):
        try:
            logs = self.driver.get_log("browser")
            return [entry["message"] for entry in logs if entry.get("level") == "SEVERE"]
        except Exception:
            return []

    def has_element(self, by, value):
        return len(self.driver.find_elements(by, value)) > 0

    def screenshot(self, path):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        self.driver.save_screenshot(path)
        return path

    def wait_for_flutter_mount(self):
        self.wait.until(
            lambda d: d.find_elements(By.TAG_NAME, "flt-glass-pane")
            or d.find_elements(By.TAG_NAME, "flutter-view")
            or d.find_elements(By.TAG_NAME, "canvas")
            or d.execute_script("return document.body && document.body.children.length > 0")
        )
