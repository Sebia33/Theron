import firebase_admin
from firebase_admin import credentials, auth, firestore
from firebase_admin.exceptions import FirebaseError
from app.config import get_settings
from app.models import UserProfile
from typing import Optional, Dict, Any
from datetime import datetime
import json
import os


class FirebaseService:
    _instance = None
    _db = None
    _initialized = False

    def __new__(cls):
        if cls._instance is None:
            cls._instance = super(FirebaseService, cls).__new__(cls)
        return cls._instance

    def __init__(self):
        if FirebaseService._initialized:
            return
        
        settings = get_settings()
        
        # Build credentials from environment variables
        cred_dict = {
            "type": "service_account",
            "project_id": settings.FIREBASE_PROJECT_ID or os.getenv("FIREBASE_PROJECT_ID", ""),
            "private_key_id": settings.FIREBASE_PRIVATE_KEY_ID or os.getenv("FIREBASE_PRIVATE_KEY_ID", ""),
            "private_key": (settings.FIREBASE_PRIVATE_KEY or os.getenv("FIREBASE_PRIVATE_KEY", "")).replace("\\n", "\n"),
            "client_email": settings.FIREBASE_CLIENT_EMAIL or os.getenv("FIREBASE_CLIENT_EMAIL", ""),
            "client_id": settings.FIREBASE_CLIENT_ID or os.getenv("FIREBASE_CLIENT_ID", ""),
            "auth_uri": "https://accounts.google.com/o/oauth2/auth",
            "token_uri": "https://oauth2.googleapis.com/token",
            "auth_provider_x509_cert_url": "https://www.googleapis.com/oauth2/v1/certs",
            "client_x509_cert_url": settings.FIREBASE_CLIENT_CERT_URL or os.getenv("FIREBASE_CLIENT_CERT_URL", ""),
            "universe_domain": "googleapis.com"
        }
        
        # Check if credentials file exists, otherwise use env vars
        cred_path = os.getenv("GOOGLE_APPLICATION_CREDENTIALS", "")
        if cred_path and os.path.exists(cred_path):
            cred = credentials.Certificate(cred_path)
        elif cred_dict.get("project_id"):
            cred = credentials.Certificate(cred_dict)
        else:
            # Fallback: try to use application default credentials
            try:
                firebase_admin.initialize_app()
                FirebaseService._db = firestore.client()
                FirebaseService._initialized = True
                return
            except Exception:
                # No credentials available, initialize without Firebase for development
                FirebaseService._initialized = True
                return
        
        try:
            firebase_admin.initialize_app(cred)
            FirebaseService._db = firestore.client()
            FirebaseService._initialized = True
        except ValueError:
            # Already initialized
            FirebaseService._db = firestore.client()
            FirebaseService._initialized = True

    @property
    def db(self):
        return FirebaseService._db

    def create_user(self, email: str, password: str, display_name: Optional[str] = None) -> UserProfile:
        try:
            user_record = auth.create_user(
                email=email,
                password=password,
                display_name=display_name or email.split("@")[0],
            )
            
            # Store additional user data in Firestore
            user_data = {
                "uid": user_record.uid,
                "email": user_record.email,
                "display_name": user_record.display_name,
                "photo_url": user_record.photo_url,
                "rating": 1500,
                "created_at": datetime.utcnow().isoformat(),
                "last_login": datetime.utcnow().isoformat(),
            }
            
            if self.db:
                self.db.collection("users").document(user_record.uid).set(user_data)
            
            return UserProfile(**user_data)
        except FirebaseError as e:
            raise Exception(f"Firebase error: {str(e)}")

    def verify_password(self, email: str, password: str) -> Optional[UserProfile]:
        # Firebase Admin SDK cannot verify passwords directly.
        # In production, use Firebase Client SDK on frontend, or implement custom auth.
        # Here we simulate by looking up user by email.
        try:
            user_record = auth.get_user_by_email(email)
            # In a real implementation, you would verify the password via Firebase Auth REST API
            # or use custom tokens. For this scaffold, we return the user profile.
            return self.get_user(user_record.uid)
        except FirebaseError:
            return None

    def get_user(self, uid: str) -> Optional[UserProfile]:
        try:
            if self.db:
                doc = self.db.collection("users").document(uid).get()
                if doc.exists:
                    data = doc.to_dict()
                    return UserProfile(**data)
            
            # Fallback to Auth
            user_record = auth.get_user(uid)
            return UserProfile(
                uid=user_record.uid,
                email=user_record.email or "",
                display_name=user_record.display_name,
                photo_url=user_record.photo_url,
            )
        except Exception:
            return None

    def update_user(self, uid: str, data: Dict[str, Any]) -> bool:
        try:
            if self.db:
                self.db.collection("users").document(uid).update(data)
            return True
        except Exception:
            return False

    def delete_user(self, uid: str) -> bool:
        try:
            auth.delete_user(uid)
            if self.db:
                self.db.collection("users").document(uid).delete()
            return True
        except Exception:
            return False

    # ─── Firestore Helpers ───

    def create_document(self, collection: str, doc_id: str, data: Dict[str, Any]):
        if self.db:
            self.db.collection(collection).document(doc_id).set(data)
        return data

    def get_document(self, collection: str, doc_id: str) -> Optional[Dict[str, Any]]:
        if not self.db:
            return None
        doc = self.db.collection(collection).document(doc_id).get()
        return doc.to_dict() if doc.exists else None

    def query_documents(self, collection: str, filters: Dict[str, Any] = None, limit: int = 100):
        if not self.db:
            return []
        query = self.db.collection(collection)
        if filters:
            for field, value in filters.items():
                query = query.where(field, "==", value)
        docs = query.limit(limit).stream()
        return [{**doc.to_dict(), "id": doc.id} for doc in docs]

    def update_document(self, collection: str, doc_id: str, data: Dict[str, Any]):
        if self.db:
            self.db.collection(collection).document(doc_id).update(data)
        return data

    def delete_document(self, collection: str, doc_id: str):
        if self.db:
            self.db.collection(collection).document(doc_id).delete()

