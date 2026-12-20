from fastapi import APIRouter, Depends, HTTPException
from fastapi.security import OAuth2PasswordRequestForm
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from ..database import get_db
from ..models import Role, Status, User
from ..schemas import LoginIn, ProfileUpdate, RegisterIn
from ..security import create_token, current_user, hash_password, verify_password
from ..utils import notify, referral_code, to_dict

router = APIRouter(prefix="/api/auth", tags=["auth"])


def _token_response(user: User) -> dict:
    return {"access_token": create_token(user), "token_type": "bearer", "user": to_dict(user)}


def _authenticate(db: Session, login: str, password: str) -> User:
    login = login.strip().lower() if "@" in login else login.strip()
    user = db.scalar(select(User).where(or_(User.email == login, User.phone == login)))
    if not user or not verify_password(password, user.password_hash):
        raise HTTPException(400, "Wrong email/phone or password")
    if not user.is_active:
        raise HTTPException(403, "Account blocked. Contact support.")
    return user


@router.post("/register", status_code=201)
def register(data: RegisterIn, db: Session = Depends(get_db)):
    email = data.email.lower() if data.email else None
    if email and db.scalar(select(User).where(User.email == email)):
        raise HTTPException(400, "Email already registered")
    if data.phone and db.scalar(select(User).where(User.phone == data.phone)):
        raise HTTPException(400, "Phone already registered")
    role = Role(data.role)
    referrer = None
    if data.referral_code:
        referrer = db.scalar(select(User).where(User.referral_code == data.referral_code.strip().upper()))
        if not referrer:
            raise HTTPException(400, "Referral code not found")
    user = User(
        referral_code=referral_code(db), referred_by_id=referrer.id if referrer else None,
        full_name=data.full_name, email=email, phone=data.phone,
        password_hash=hash_password(data.password), role=role,
        # partners must be verified by admin before their listings go live
        verification=Status.approved if role == Role.user else Status.pending,
    )
    db.add(user)
    if referrer:
        referrer.loyalty_points += 50
        user.loyalty_points = 50
    db.commit()
    if referrer:
        notify(db, referrer.id, "Your friend joined!", f"{user.full_name} used your code. +50 points")
        db.commit()
    return _token_response(user)


@router.post("/login")
def login(data: LoginIn, db: Session = Depends(get_db)):
    return _token_response(_authenticate(db, data.login, data.password))


@router.post("/token", include_in_schema=True)
def token(form: OAuth2PasswordRequestForm = Depends(), db: Session = Depends(get_db)):
    """OAuth2 form login, used by the Swagger 'Authorize' button."""
    return _token_response(_authenticate(db, form.username, form.password))


@router.get("/me")
def me(user: User = Depends(current_user)):
    return to_dict(user)


@router.patch("/me")
def update_me(data: ProfileUpdate, user: User = Depends(current_user), db: Session = Depends(get_db)):
    values = data.model_dump(exclude_unset=True)
    if "phone" in values and values["phone"]:
        other = db.scalar(select(User).where(User.phone == values["phone"], User.id != user.id))
        if other:
            raise HTTPException(400, "Phone already used")
    for k, v in values.items():
        setattr(user, k, v)
    db.add(user)
    db.commit()
    return to_dict(user)
