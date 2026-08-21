import asyncio
import json
from collections import defaultdict
from uuid import UUID
from fastapi import WebSocket
from app.redis import redis_client as redis

class ConnectionManager:
    def __init__(self) -> None:
        self._connections: dict[UUID,set[WebSocket]] = defaultdict(set)
        self._lock = asyncio.Lock()

    async def connect(self,device_id: UUID,ws: WebSocket) -> None:
        await ws.accept()
        async with self._lock:
            self._connections[device_id].add(ws)
        await redis.set(f"presence:{device_id}",b"1",ex=90)

    async def disconnect(self,device_id: UUID,ws: WebSocket) -> None:
        async with self._lock:
            self._connections[device_id].discard(ws)
            if not self._connections[device_id]:
                self._connections.pop(device_id,None)
                await redis.delete(f"presence:{device_id}")

    async def send(self,device_id: UUID,payload: dict) -> bool:
        async with self._lock:
            sockets = list(self._connections.get(device_id,set()))
        if not sockets:
            return False
        raw = json.dumps(payload,separators=(",",":"))
        delivered = False
        for ws in sockets:
            try:
                await ws.send_text(raw)
                delivered = True
            except Exception:
                await self.disconnect(device_id,ws)
        await redis.set(f"presence:{device_id}",b"1",ex=90)
        return delivered

    async def is_online(self,device_id: UUID) -> bool:
        return bool(self._connections.get(device_id))

manager = ConnectionManager()
