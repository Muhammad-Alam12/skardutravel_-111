"""Tiny websocket hub for chat, driver live location and notifications. No paid service needed."""
import asyncio
from collections import defaultdict

from fastapi import WebSocket


class ConnectionManager:
    def __init__(self):
        self.active: dict[int, set[WebSocket]] = defaultdict(set)
        self.loop: asyncio.AbstractEventLoop | None = None

    async def connect(self, user_id: int, ws: WebSocket):
        await ws.accept()
        self.loop = asyncio.get_running_loop()
        self.active[user_id].add(ws)

    def disconnect(self, user_id: int, ws: WebSocket):
        self.active[user_id].discard(ws)

    async def send(self, user_id: int, payload: dict):
        for ws in list(self.active.get(user_id, ())):
            try:
                await ws.send_json(payload)
            except Exception:
                self.disconnect(user_id, ws)

    def send_later(self, user_id: int, payload: dict):
        """Call from sync code (normal endpoints run in a threadpool)."""
        if not self.active.get(user_id) or not self.loop:
            return
        asyncio.run_coroutine_threadsafe(self.send(user_id, payload), self.loop)


manager = ConnectionManager()
