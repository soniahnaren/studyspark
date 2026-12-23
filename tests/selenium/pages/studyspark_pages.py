from selenium.webdriver.common.by import By
from .base_page import BasePage


class StudySparkWebPage(BasePage):
    def load_home(self, base_url):
        self.open(base_url)
        self.wait_for_flutter_mount()

    def load_route(self, base_url, route):
        self.open(f"{base_url}{route}")
        self.wait_for_flutter_mount()

    def get_title(self):
        return self.driver.title

    def get_meta(self, name):
        els = self.driver.find_elements(By.CSS_SELECTOR, f'meta[name="{name}"]')
        return els[0].get_attribute("content") if els else None

    def get_base_href(self):
        els = self.driver.find_elements(By.TAG_NAME, "base")
        return els[0].get_attribute("href") if els else None

    def get_scripts(self):
        return [s.get_attribute("src") for s in self.driver.find_elements(By.TAG_NAME, "script") if s.get_attribute("src")]

    def has_horizontal_overflow(self):
        return self.driver.execute_script(
            "return document.documentElement.scrollWidth > window.innerWidth + 2;"
        )
