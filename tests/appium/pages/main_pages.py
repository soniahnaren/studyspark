from appium.webdriver.common.appiumby import AppiumBy
from .base_page import BaseMobilePage


class MainMobilePages(BaseMobilePage):
    def is_app_foreground(self, expected_package="com.example.studyspark"):
        return self.current_package() == expected_package

    def navigate_tab(self, label):
        return self.tap_if_present(AppiumBy.ACCESSIBILITY_ID, label)
