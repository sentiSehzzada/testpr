import base64, uuid
from datetime import datetime, timedelta, timezone
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select, update
from sqlalchemy.ext.asyncio import AsyncSession
from app.database import db
from app.models import Story, StoryView, User, Device
from app.schemas import StoryCreate, StoryResponse
router=APIRouter(prefix="/v1/stories",tags=["stories"])

@router.post("",response_model=StoryResponse)
async def create(payload:StoryCreate,session:AsyncSession=Depends(db)):
    user=(await session.execute(select(User).where(User.id==payload.user_id,User.status=="active"))).scalar_one_or_none()
    if user is None: raise HTTPException(404,"User not found")
    now=datetime.now(timezone.utc)
    story=Story(user_id=user.id,media_type=payload.media_type,encrypted_object_key=payload.encrypted_object_key,encrypted_metadata=base64.b64decode(payload.encrypted_metadata_b64),expires_at=now+timedelta(hours=24))
    session.add(story); await session.commit(); await session.refresh(story)
    return StoryResponse(id=story.id,user_id=story.user_id,media_type=story.media_type,encrypted_object_key=story.encrypted_object_key,encrypted_metadata_b64=base64.b64encode(story.encrypted_metadata).decode(),status=story.status,created_at=story.created_at,expires_at=story.expires_at)

@router.get("",response_model=list[StoryResponse])
async def list_active(session:AsyncSession=Depends(db)):
    now=datetime.now(timezone.utc)
    await session.execute(update(Story).where(Story.expires_at<=now,Story.status=="active").values(status="expired"))
    await session.commit()
    result=await session.execute(select(Story).where(Story.status=="active",Story.expires_at>now).order_by(Story.created_at.desc()))
    return [StoryResponse(id=s.id,user_id=s.user_id,media_type=s.media_type,encrypted_object_key=s.encrypted_object_key,encrypted_metadata_b64=base64.b64encode(s.encrypted_metadata).decode(),status=s.status,created_at=s.created_at,expires_at=s.expires_at) for s in result.scalars().all()]

@router.post("/{story_id}/view")
async def view(story_id:uuid.UUID,device_id:uuid.UUID,session:AsyncSession=Depends(db)):
    story=(await session.execute(select(Story).where(Story.id==story_id,Story.status=="active"))).scalar_one_or_none()
    device=(await session.execute(select(Device).where(Device.id==device_id,Device.status=="active"))).scalar_one_or_none()
    if story is None or device is None: raise HTTPException(404,"Story or device not found")
    existing=(await session.execute(select(StoryView).where(StoryView.story_id==story.id,StoryView.viewer_device_id==device.id))).scalar_one_or_none()
    if existing is None: session.add(StoryView(story_id=story.id,viewer_device_id=device.id)); await session.commit()
    return {"ok":True}
