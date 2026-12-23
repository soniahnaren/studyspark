"""
StudySpark Web Load Test Scenarios (Web ONLY — never mobile).

Baseline requirement:
  - 100 virtual users (LOCUST_USERS=100)
  - Running continuously for 1 minute (LOCUST_RUN_TIME=1m)
  - Measures: Requests/sec (RPS), Min / Avg / Max response time (ms), failure rate
"""

from locust import HttpUser, task, between


class StudySparkWebUser(HttpUser):
    wait_time = between(0.2, 0.8)

    @task(5)
    def load_homepage(self):
        self.client.get("/", name="GET / (index.html)")

    @task(3)
    def load_manifest(self):
        self.client.get("/manifest.json", name="GET /manifest.json")

    @task(3)
    def load_bootstrap(self):
        self.client.get("/flutter_bootstrap.js", name="GET /flutter_bootstrap.js")

    @task(2)
    def load_flutter_js(self):
        self.client.get("/flutter.js", name="GET /flutter.js")

    @task(2)
    def load_favicon(self):
        self.client.get("/favicon.png", name="GET /favicon.png")

    @task(1)
    def load_service_worker(self):
        self.client.get("/flutter_service_worker.js", name="GET /flutter_service_worker.js")

    @task(1)
    def load_version(self):
        self.client.get("/version.json", name="GET /version.json")

    @task(1)
    def load_icon_192(self):
        self.client.get("/icons/Icon-192.png", name="GET /icons/Icon-192.png")
