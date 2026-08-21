import base64, uuid
from datetime import datetime, timezone
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from app.database import get_db
from app.models import MessageEnvelope, Device, Conversation, ConversationMember
from app.schemas import MessageSend, MessageResponse, Ack
from app.services.connections import manager
router=APIRouter(prefix="/v1/messages",tags=["messages"])

@router.post("",response_model=MessageResponse)
async def send(payload:MessageSend,session:AsyncSession=Depends(get_db)):
    sender=(await session.execute(select(Device).where(Device.id==payload.sender_device_id,Device.status=="active"))).scalar_one_or_none()
    if sender is None: raise HTTPException(403,"Sender device is invalid")
    recipient=(await session.execute(select(Device).where(Device.id==payload.recipient_device_id,Device.status=="active"))).scalar_one_or_none()
    if recipient is None: raise HTTPException(404,"Recipient device is unavailable")

    conversation_id = payload.conversation_id

    member=(await session.execute(
        select(ConversationMember).where(
            ConversationMember.conversation_id==conversation_id,
            ConversationMember.user_id==sender.user_id,
        )
    )).scalar_one_or_none()

    if member is None:
        # The current mobile client may supply the sender device UUID
        # instead of the actual conversation UUID. Resolve the direct
        # conversation from the two device owners.
        result = await session.execute(
            select(Conversation)
            .join(ConversationMember)
            .where(
                Conversation.conversation_type=="direct",
                ConversationMember.user_id==sender.user_id,
            )
        )

        found = None
        for conv in result.scalars().all():
            members = (
                await session.execute(
                    select(ConversationMember).where(
                        ConversationMember.conversation_id==conv.id
                    )
                )
            ).scalars().all()

            if {m.user_id for m in members} == {
                sender.user_id,
                recipient.user_id,
            }:
                found = conv
                break

        if found is None:
            found = Conversation(conversation_type="direct")
            session.add(found)
            await session.flush()

            session.add_all([
                ConversationMember(
                    conversation_id=found.id,
                    user_id=sender.user_id,
                ),
                ConversationMember(
                    conversation_id=found.id,
                    user_id=recipient.user_id,
                ),
            ])
            await session.flush()

        conversation_id = found.id

    try: ciphertext=base64.b64decode(payload.ciphertext_b64,validate=True)
    except Exception as exc: raise HTTPException(400,"Invalid ciphertext encoding") from exc
    msg=MessageEnvelope(conversation_id=conversation_id,sender_device_id=sender.id,recipient_device_id=recipient.id,kind=payload.kind,ciphertext=ciphertext,envelope_version=payload.envelope_version)
    session.add(msg); await session.commit(); await session.refresh(msg)
    delivered=await manager.send(recipient.id,{"type":"message","message_id":str(msg.id),"conversation_id":str(msg.conversation_id),"sender_device_id":str(msg.sender_device_id),"recipient_device_id":str(msg.recipient_device_id),"kind":msg.kind,"ciphertext_b64":payload.ciphertext_b64,"envelope_version":msg.envelope_version,"created_at":msg.created_at.isoformat()})
    if delivered:
        msg.delivery_status="delivered"; msg.delivered_at=datetime.now(timezone.utc); await session.commit(); await session.refresh(msg)
    return MessageResponse(id=msg.id,conversation_id=msg.conversation_id,recipient_device_id=msg.recipient_device_id,sender_device_id=msg.sender_device_id,kind=msg.kind,delivery_status=msg.delivery_status,ciphertext_b64=payload.ciphertext_b64,envelope_version=msg.envelope_version,created_at=msg.created_at)

@router.get("/pending/{device_id}",response_model=list[MessageResponse])
async def pending(device_id:uuid.UUID,session:AsyncSession=Depends(get_db)):
    result=await session.execute(select(MessageEnvelope).where(MessageEnvelope.recipient_device_id==device_id,MessageEnvelope.delivery_status!="read").order_by(MessageEnvelope.created_at.asc()).limit(1000))
    rows=result.scalars().all()
    return [MessageResponse(id=m.id,conversation_id=m.conversation_id,recipient_device_id=m.recipient_device_id,sender_device_id=m.sender_device_id,kind=m.kind,delivery_status=m.delivery_status,ciphertext_b64=base64.b64encode(m.ciphertext).decode(),envelope_version=m.envelope_version,created_at=m.created_at) for m in rows]

@router.post("/ack")
async def ack(payload:Ack,session:AsyncSession=Depends(get_db)):
    msg=(await session.execute(select(MessageEnvelope).where(MessageEnvelope.id==payload.message_id))).scalar_one_or_none()
    if msg is None: raise HTTPException(404,"Message not found")
    now=datetime.now(timezone.utc)
    if payload.status=="delivered": msg.delivery_status="delivered"; msg.delivered_at=now
    else: msg.delivery_status="read"; msg.read_at=now
    await session.commit()
    return {"ok":True}
