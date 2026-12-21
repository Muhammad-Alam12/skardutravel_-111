import os
import uuid

import mimetypes

from fastapi import APIRouter, Depends, HTTPException, UploadFile
from fastapi.responses import FileResponse, Response
from sqlalchemy import select
from sqlalchemy.orm import Session

from ..config import settings
from ..database import get_db
from ..models import StoredFile, User
from ..security import current_user

router = APIRouter(prefix="/api/uploads", tags=["uploads"])
ALLOWED = {".jpg", ".jpeg", ".png", ".webp", ".pdf", ".gpx"}
MAX_BYTES = 8 * 1024 * 1024


@router.post("")
async def upload(file: UploadFile, user: User = Depends(current_user), db: Session = Depends(get_db)):
    """Files are stored on your own server's disk (free). Served back at /uploads/<name>."""
    ext = os.path.splitext(file.filename or "")[1].lower()
    if ext not in ALLOWED:
        raise HTTPException(400, f"File type not allowed. Use: {', '.join(sorted(ALLOWED))}")
    data = await file.read()
    if len(data) > MAX_BYTES:
        raise HTTPException(400, "File too large (max 8 MB)")
    name = f"{user.id}_{uuid.uuid4().hex}{ext}"
    if settings.UPLOAD_STORAGE == "db":
        db.add(StoredFile(name=name, content_type=file.content_type or mimetypes.guess_type(name)[0]
                          or "application/octet-stream", data=data))
        db.commit()
        return {"url": f"/uploads/{name}"}
    os.makedirs(settings.UPLOAD_DIR, exist_ok=True)
    with open(os.path.join(settings.UPLOAD_DIR, name), "wb") as f:
        f.write(data)
    return {"url": f"/uploads/{name}"}


files_router = APIRouter(tags=["uploads"])


@files_router.get("/uploads/{name}")
def get_file(name: str, db: Session = Depends(get_db)):
    """Serves an upload from disk, or from the database when UPLOAD_STORAGE=db."""
    if "/" in name or ".." in name:
        raise HTTPException(404, "Not found")
    path = os.path.join(settings.UPLOAD_DIR, name)
    if os.path.isfile(path):
        return FileResponse(path)
    f = db.scalar(select(StoredFile).where(StoredFile.name == name))
    if not f:
        raise HTTPException(404, "Not found")
    return Response(f.data, media_type=f.content_type, headers={"Cache-Control": "public, max-age=31536000"})
