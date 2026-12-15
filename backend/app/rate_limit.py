"""Lightweight in-memory sliding-window rate limiter middleware for Outpost."""

from __future__ import annotations

import os
import threading
import time
from collections import deque
from typing import Callable

from starlette.middleware.base import BaseHTTPMiddleware
from starlette.requests import Request
from starlette.responses import JSONResponse, Response

# (path_prefix, max_requests, window_seconds)
DEFAULT_RULES: tuple[tuple[str, int, int], ...] = (
    ("/auth/login", 10, 60),
    ("/sync", 60, 60),
    ("/explain", 60, 60),
    ("/transcribe", 30, 60),
    ("/cases", 120, 60),
    ("/eval", 60, 60),
)

MAX_BUCKETS = 10_000
PURGE_INTERVAL_CALLS = 200
PURGE_THRESHOLD_BUCKETS = 5_000


class SlidingWindowRateLimiter:
    """Thread-safe per-IP sliding-window counter with bounded memory."""

    def __init__(self, rules: tuple[tuple[str, int, int], ...] = DEFAULT_RULES) -> None:
        self._rules = rules
        self._max_window = max((w for _, _, w in rules), default=60)
        self._buckets: dict[tuple[str, str], deque[float]] = {}
        self._calls_since_purge = 0
        self._lock = threading.Lock()

    def reset(self) -> None:
        """Clears all rate-limit buckets (useful for tests)."""
        with self._lock:
            self._buckets.clear()
            self._calls_since_purge = 0

    def _purge_stale_locked(self, now: float) -> None:
        """Removes expired buckets and enforces the 10,000-bucket ceiling."""
        stale_cutoff = now - self._max_window
        stale_keys = [
            k
            for k, dq in self._buckets.items()
            if not dq or dq[-1] <= stale_cutoff
        ]
        for k in stale_keys:
            del self._buckets[k]

        if len(self._buckets) > MAX_BUCKETS:
            # Evict oldest-activity keys first.
            excess = len(self._buckets) - MAX_BUCKETS
            oldest_keys = sorted(
                self._buckets.keys(),
                key=lambda k: self._buckets[k][-1] if self._buckets[k] else 0.0,
            )[:excess]
            for k in oldest_keys:
                del self._buckets[k]

    def check(self, client_ip: str, path: str) -> tuple[bool, int]:
        """Returns `(allowed, retry_after_seconds)` for the given IP and path."""
        matched = next(
            (
                (prefix, limit, window)
                for prefix, limit, window in self._rules
                if path.startswith(prefix)
            ),
            None,
        )
        if matched is None:
            return True, 0

        prefix, limit, window = matched
        now = time.monotonic()
        cutoff = now - window
        key = (client_ip, prefix)

        with self._lock:
            self._calls_since_purge += 1
            if (
                self._calls_since_purge >= PURGE_INTERVAL_CALLS
                or len(self._buckets) > PURGE_THRESHOLD_BUCKETS
            ):
                self._purge_stale_locked(now)
                self._calls_since_purge = 0

            bucket = self._buckets.get(key)
            if bucket is None:
                if len(self._buckets) >= MAX_BUCKETS:
                    self._purge_stale_locked(now)
                bucket = deque()
                self._buckets[key] = bucket

            while bucket and bucket[0] <= cutoff:
                bucket.popleft()

            if len(bucket) >= limit:
                retry_after = max(1, int(window - (now - bucket[0])) + 1)
                return False, retry_after

            bucket.append(now)
            return True, 0


class RateLimitMiddleware(BaseHTTPMiddleware):
    """Enforces sliding-window rate limits per client IP and endpoint prefix."""

    def __init__(self, app, limiter: SlidingWindowRateLimiter | None = None) -> None:  # type: ignore[no-untyped-def]
        super().__init__(app)
        self.limiter = limiter or SlidingWindowRateLimiter()

    async def dispatch(
        self, request: Request, call_next: Callable[[Request], Response]
    ) -> Response:
        if os.getenv("OUTPOST_DISABLE_RATE_LIMIT", "").strip().lower() in {
            "1",
            "true",
            "yes",
        }:
            return await call_next(request)  # type: ignore[misc]

        trust_proxy = os.getenv("TRUST_PROXY_HEADERS", "").strip().lower() in {
            "1",
            "true",
            "yes",
        }
        if trust_proxy:
            forwarded = request.headers.get("x-forwarded-for", "").split(",")[0].strip()
            client_ip = forwarded or (request.client.host if request.client else "unknown")
        else:
            client_ip = request.client.host if request.client else "unknown"

        allowed, retry_after = self.limiter.check(client_ip, request.url.path)
        if not allowed:
            return JSONResponse(
                status_code=429,
                content={"detail": "Too many requests. Please try again shortly."},
                headers={"Retry-After": str(retry_after)},
            )

        return await call_next(request)  # type: ignore[misc]
