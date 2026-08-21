from fastapi import APIRouter
from app.config import settings
router=APIRouter(prefix="/v1/calls",tags=["calls"])
@router.get("/ice-config")
async def ice_config():
    cfg=settings()
    return {"ice_servers":[{"urls":["stun:stun.l.google.com:19302"]},{"urls":[cfg.turn_server],"username":cfg.turn_username,"credential":cfg.turn_credential}]}
