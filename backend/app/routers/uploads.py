import os
import uuid

from fastapi import APIRouter, Depends, HTTPException, UploadFile

from ..config import settings
from ..models import User
from ..security import current_user

router = APIRouter(prefix="/api/uploads", tags=["uploads"])
ALLOWED = {".jpg", ".jpeg", ".png", ".webp", ".pdf", ".gpx"}
MAX_BYTES = 8 * 1024 * 1024


@router.post("")
async def upload(file: UploadFile, user: User = Depends(current_user)):
    """Files are stored on your own server's disk (free). Served back at /uploads/<name>."""
    ext = os.path.splitext(file.filename or "")[1].lower()
    if ext not in ALLOWED:
        raise HTTPException(400, f"File type not allowed. Use: {', '.join(sorted(ALLOWED))}")
    data = await file.read()
    if len(data) > MAX_BYTES:
        raise HTTPException(400, "File too large (max 8 MB)")
    name = f"{user.id}_{uuid.uuid4().hex}{ext}"
    os.makedirs(settings.UPLOAD_DIR, exist_ok=True)
    with open(os.path.join(settings.UPLOAD_DIR, name), "wb") as f:
        f.write(data)
    return {"url": f"/uploads/{name}"}
