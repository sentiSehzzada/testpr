from fastapi import APIRouter
from app.database import check_db
from app.redis import check_redis
router=APIRouter()
@router.get("/health")
async def health():
    db_ok=True
    redis_ok=True
    try: await check_db()
    except Exception: db_ok=False
    try: await check_redis()
    except Exception: redis_ok=False
    return {"status":"ok" if db_ok and redis_ok else "degraded","database":db_ok,"redis":redis_ok}
