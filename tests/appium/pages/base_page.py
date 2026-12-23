import os
from selenium.webdriver.support.ui import WebDriverWait
from selenium.webdriver.support import expected_conditions as EC


class BaseMobilePage:
    def __init__(self, driver, timeout=15):
        self.driver = driver
        self.wait = WebDriverWait(driver, timeout)

    def screenshot(self, path):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        self.driver.save_screenshot(path)
        return path

    def tap_if_present(self, by, value):
        els = self.driver.find_elements(by, value)
        if els:
            els[0].click()
            return True
        return False

    def go_back(self):
        self.driver.back()

    def swipe_vertical(self, start_ratio=0.8, end_ratio=0.2, duration=500):
        size = self.driver.get_window_size()
        x = size["width"] // 2
        y1 = int(size["height"] * start_ratio)
        y2 = int(size["height"] * end_ratio)
        self.driver.swipe(x, y1, x, y2, duration)

    def current_activity(self):
        return self.driver.current_activity

    def current_package(self):
        return self.driver.current_package
