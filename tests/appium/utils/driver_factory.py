from appium import webdriver
from appium.options.android import UiAutomator2Options
from .config import APPIUM_SERVER_URL, APK_PATH, APP_PACKAGE, APP_ACTIVITY, DEVICE_NAME, PLATFORM_VERSION


def create_android_driver():
    opts = UiAutomator2Options()
    opts.platform_name = "Android"
    opts.automation_name = "UiAutomator2"
    opts.device_name = DEVICE_NAME
    if PLATFORM_VERSION:
        opts.platform_version = PLATFORM_VERSION
    opts.app = APK_PATH
    opts.app_package = APP_PACKAGE
    opts.app_activity = APP_ACTIVITY
    opts.no_reset = False
    opts.auto_grant_permissions = True
    opts.new_command_timeout = 120
    return webdriver.Remote(command_executor=APPIUM_SERVER_URL, options=opts)
