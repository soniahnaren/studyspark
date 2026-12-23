from appium.webdriver.common.appiumby import AppiumBy
from .base_page import BaseMobilePage


class SplashAndAuthPages(BaseMobilePage):
    def skip_onboarding(self):
        return self.tap_if_present(AppiumBy.ACCESSIBILITY_ID, "Skip")

    def enter_login(self, email, password):
        fields = self.driver.find_elements(AppiumBy.CLASS_NAME, "android.widget.EditText")
        if len(fields) >= 2:
            fields[0].clear()
            fields[0].send_keys(email)
            fields[1].clear()
            fields[1].send_keys(password)
            return True
        return False

    def tap_login(self):
        return self.tap_if_present(AppiumBy.ACCESSIBILITY_ID, "Login")
