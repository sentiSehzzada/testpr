import json, uuid
from datetime import datetime, timezone
from fastapi import APIRouter, WebSocket, WebSocketDisconnect
from sqlalchemy import select
from app.database import AsyncSessionLocal
from app.models import Device, MessageEnvelope
from app.services.connections import manager
router=APIRouter()

@router.websocket("/ws/{device_id}")
async def websocket(ws:WebSocket,device_id:uuid.UUID):
    async with AsyncSessionLocal() as session:
        device=(await session.execute(select(Device).where(Device.id==device_id,Device.status=="active"))).scalar_one_or_none()
        if device is None:
            await ws.close(code=1008,reason="Unknown device")
            return
    await manager.connect(device_id,ws)
    try:
        async with AsyncSessionLocal() as session:
            pending=(await session.execute(select(MessageEnvelope).where(MessageEnvelope.recipient_device_id==device_id,MessageEnvelope.delivery_status!="read").order_by(MessageEnvelope.created_at.asc()).limit(1000))).scalars().all()
            for msg in pending:
                await ws.send_text(json.dumps({"type":"message","message_id":str(msg.id),"conversation_id":str(msg.conversation_id),"sender_device_id":str(msg.sender_device_id),"recipient_device_id":str(msg.recipient_device_id),"kind":msg.kind,"ciphertext_b64":__import__('base64').b64encode(msg.ciphertext).decode(),"envelope_version":msg.envelope_version,"created_at":msg.created_at.isoformat()},separators=(",",":")))
        while True:
            raw=await ws.receive_text()
            event=json.loads(raw)
            event_type=event.get("type")
            if event_type=="ping":
                await ws.send_json({"type":"pong","at":datetime.now(timezone.utc).isoformat()})
            elif event_type in {"typing","call_offer","call_answer","ice_candidate","call_hangup"}:
                target=uuid.UUID(event["target_device_id"])
                event["from_device_id"]=str(device_id)
                await manager.send(target,event)
            elif event_type=="ack":
                message_id=uuid.UUID(event["message_id"])
                status=event["status"]
                async with AsyncSessionLocal() as session:
                    msg=(await session.execute(select(MessageEnvelope).where(MessageEnvelope.id==message_id,MessageEnvelope.recipient_device_id==device_id))).scalar_one_or_none()
                    if msg is not None and status in {"delivered","read"}:
                        msg.delivery_status=status
                        now=datetime.now(timezone.utc)
                        if status=="delivered": msg.delivered_at=now
                        else: msg.read_at=now
                        await session.commit()
    except WebSocketDisconnect:
        pass
    finally:
        await manager.disconnect(device_id,ws)
