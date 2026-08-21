import base64, hashlib, math, uuid
from datetime import datetime, timedelta, timezone
from fastapi import APIRouter, Depends, HTTPException, UploadFile, File, Header
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from app.config import settings
from app.database import db
from app.models import Device, UploadSession, UploadChunk
from app.schemas import UploadCreate, UploadCreated, UploadComplete
from app.services.storage import storage
router=APIRouter(prefix="/v1/uploads",tags=["uploads"])

def b64(value:str)->bytes:
    try:return base64.b64decode(value,validate=True)
    except Exception as exc:raise HTTPException(400,"Invalid base64 SHA-256") from exc

@router.post("",response_model=UploadCreated)
async def create(payload:UploadCreate,session:AsyncSession=Depends(db)):
    device=(await session.execute(select(Device).where(Device.id==payload.owner_device_id,Device.status=="active"))).scalar_one_or_none()
    if device is None: raise HTTPException(403,"Invalid device")
    if payload.encrypted_size>settings().max_file_size_bytes+settings().upload_chunk_size_bytes: raise HTTPException(413,"File exceeds configured maximum")
    if payload.total_chunks!=math.ceil(payload.encrypted_size/settings().upload_chunk_size_bytes): raise HTTPException(400,"Invalid chunk count")
    upload=UploadSession(owner_device_id=device.id,object_key=f"uploads/{uuid.uuid4()}",encrypted_size=payload.encrypted_size,chunk_size=settings().upload_chunk_size_bytes,total_chunks=payload.total_chunks,content_sha256=b64(payload.content_sha256_b64),expires_at=datetime.now(timezone.utc)+timedelta(hours=24))
    session.add(upload); await session.commit(); await session.refresh(upload)
    return UploadCreated(upload_id=upload.id,chunk_size=upload.chunk_size,total_chunks=upload.total_chunks,expires_at=upload.expires_at)

@router.put("/{upload_id}/chunks/{chunk_index}")
async def chunk(upload_id:uuid.UUID,chunk_index:int,file:UploadFile=File(...),x_chunk_sha256:str=Header(...),session:AsyncSession=Depends(db)):
    upload=(await session.execute(select(UploadSession).where(UploadSession.id==upload_id))).scalar_one_or_none()
    if upload is None: raise HTTPException(404,"Upload not found")
    if upload.status in {"completed","aborted","expired"}: raise HTTPException(409,"Upload is closed")
    if datetime.now(timezone.utc)>upload.expires_at: upload.status="expired"; await session.commit(); raise HTTPException(410,"Upload expired")
    if chunk_index<0 or chunk_index>=upload.total_chunks: raise HTTPException(400,"Invalid chunk index")
    data=await file.read(upload.chunk_size+1)
    if len(data)>upload.chunk_size: raise HTTPException(413,"Chunk exceeds 5 MiB")
    digest=hashlib.sha256(data).digest()
    try: expected=bytes.fromhex(x_chunk_sha256)
    except ValueError as exc: raise HTTPException(400,"Invalid chunk digest") from exc
    if digest!=expected: raise HTTPException(400,"Chunk integrity check failed")
    key=f"{upload.object_key}/chunks/{chunk_index:08d}"
    existing=(await session.execute(select(UploadChunk).where(UploadChunk.upload_session_id==upload.id,UploadChunk.chunk_index==chunk_index))).scalar_one_or_none()
    await storage.put(key,data)
    if existing is None:
        session.add(UploadChunk(upload_session_id=upload.id,chunk_index=chunk_index,chunk_size=len(data),sha256=digest,storage_key=key)); upload.completed_chunks+=1
    else:
        existing.chunk_size=len(data); existing.sha256=digest; existing.storage_key=key
    upload.status="uploading"
    await session.commit()
    return {"ok":True,"chunk_index":chunk_index,"completed_chunks":upload.completed_chunks,"total_chunks":upload.total_chunks}

@router.post("/{upload_id}/complete")
async def complete(upload_id:uuid.UUID,payload:UploadComplete,session:AsyncSession=Depends(db)):
    upload=(await session.execute(select(UploadSession).where(UploadSession.id==upload_id))).scalar_one_or_none()
    if upload is None: raise HTTPException(404,"Upload not found")
    if upload.completed_chunks!=upload.total_chunks: raise HTTPException(409,"Not all chunks have been uploaded")
    if b64(payload.content_sha256_b64)!=upload.content_sha256: raise HTTPException(400,"File integrity hash does not match upload declaration")
    upload.status="completed"; upload.completed_at=datetime.now(timezone.utc); await session.commit()
    return {"ok":True,"object_key":upload.object_key}
