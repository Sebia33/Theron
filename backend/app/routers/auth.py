from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import HTTPBearer
from datetime import datetime, timedelta
from jose import jwt
from app.config import get_settings, Settings
from app.models import UserRegister, UserLogin, Token, UserProfile
from app.dependencies import get_firebase_service, get_current_user
from app.services.firebase_service import FirebaseService

router = APIRouter()
security = HTTPBearer()


def create_access_token(data: dict, settings: Settings) -> str:
    to_encode = data.copy()
    expire = datetime.utcnow() + timedelta(minutes=settings.ACCESS_TOKEN_EXPIRE_MINUTES)
    to_encode.update({"exp": expire})
    return jwt.encode(to_encode, settings.SECRET_KEY, algorithm=settings.ALGORITHM)


@router.post("/register", response_model=Token)
async def register(
    user_data: UserRegister,
    settings: Settings = Depends(get_settings),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    user = firebase.create_user(
        email=user_data.email,
        password=user_data.password,
        display_name=user_data.display_name,
    )
    if not user:
        raise HTTPException(status_code=400, detail="Registration failed")

    token = create_access_token({"sub": user.uid}, settings)
    return Token(
        access_token=token,
        expires_in=settings.ACCESS_TOKEN_EXPIRE_MINUTES * 60,
    )


@router.post("/login", response_model=Token)
async def login(
    user_data: UserLogin,
    settings: Settings = Depends(get_settings),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    success = firebase.verify_password(user_data.email, user_data.password)
    if not success:
        raise HTTPException(status_code=401, detail="Invalid credentials")

    user = firebase.get_user_by_email(user_data.email)
    token = create_access_token({"sub": user.uid}, settings)
    return Token(
        access_token=token,
        expires_in=settings.ACCESS_TOKEN_EXPIRE_MINUTES * 60,
    )


@router.get("/me", response_model=UserProfile)
async def get_me(user: UserProfile = Depends(get_current_user)):
    return user


@router.put("/me", response_model=UserProfile)
async def update_profile(
    display_name: str = None,
    photo_url: str = None,
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    updated = firebase.update_user(user.uid, display_name=display_name, photo_url=photo_url)
    if not updated:
        raise HTTPException(status_code=400, detail="Update failed")
    return firebase.get_user(user.uid)

