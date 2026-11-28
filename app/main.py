"""demo-api: a small FastAPI service used to exercise the platform.

It exposes Prometheus metrics so Argo Rollouts can judge each canary, and an
ERROR_RATE knob so you can ship a deliberately bad release and watch it roll back.
"""
import os
import random
import time

from fastapi import FastAPI, HTTPException, Request, Response
from prometheus_client import CONTENT_TYPE_LATEST, Counter, Histogram, generate_latest

def version() -> str:
    return os.getenv("APP_VERSION", "dev")


def error_rate() -> float:
    """Read per request so a config change is picked up without a restart (and tests stay simple)."""
    return float(os.getenv("ERROR_RATE", "0"))


app = FastAPI(title="demo-api")

REQUESTS = Counter("http_requests_total", "HTTP requests", ["method", "path", "status"])
LATENCY = Histogram("http_request_duration_seconds", "Request latency", ["path"],
                    buckets=(0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5))


@app.middleware("http")
async def record_metrics(request: Request, call_next):
    start = time.perf_counter()
    status = 500
    try:
        response = await call_next(request)
        status = response.status_code
        return response
    finally:
        path = request.url.path
        if path != "/metrics":
            REQUESTS.labels(request.method, path, str(status)).inc()
            LATENCY.labels(path).observe(time.perf_counter() - start)


@app.get("/healthz")
def healthz():
    return {"status": "ok"}


@app.get("/")
def root():
    rate = error_rate()
    if rate and random.random() < rate:
        raise HTTPException(status_code=500, detail="injected failure")
    return {"service": "demo-api", "version": version()}


@app.get("/metrics")
def metrics():
    return Response(generate_latest(), media_type=CONTENT_TYPE_LATEST)
