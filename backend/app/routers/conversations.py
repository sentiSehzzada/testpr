import uuid
from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from app.database import get_db
from app.models import Conversation, ConversationMember, Device
router=APIRouter(prefix='/v1/conversations',tags=['conversations'])
class DirectCreate(BaseModel):
    device_a: uuid.UUID
    device_b: uuid.UUID
class DirectResponse(BaseModel):
    conversation_id: uuid.UUID
@router.post('/direct',response_model=DirectResponse)
async def direct(payload:DirectCreate,session:AsyncSession=Depends(get_db)):
    a=(await session.execute(select(Device).where(Device.id==payload.device_a,Device.status=='active'))).scalar_one_or_none()
    b=(await session.execute(select(Device).where(Device.id==payload.device_b,Device.status=='active'))).scalar_one_or_none()
    if a is None or b is None or a.user_id==b.user_id: raise HTTPException(400,'Invalid direct conversation devices')
    q=await session.execute(select(Conversation).join(ConversationMember).where(Conversation.conversation_type=='direct',ConversationMember.user_id==a.user_id).group_by(Conversation.id).having(__import__('sqlalchemy').func.count(ConversationMember.user_id)==2))
    for conv in q.scalars().all():
        members=(await session.execute(select(ConversationMember).where(ConversationMember.conversation_id==conv.id))).scalars().all()
        if {m.user_id for m in members}=={a.user_id,b.user_id}: return DirectResponse(conversation_id=conv.id)
    conv=Conversation(conversation_type='direct'); session.add(conv); await session.flush(); session.add_all([ConversationMember(conversation_id=conv.id,user_id=a.user_id),ConversationMember(conversation_id=conv.id,user_id=b.user_id)]); await session.commit(); return DirectResponse(conversation_id=conv.id)
