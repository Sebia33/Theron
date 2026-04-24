from pydantic import BaseModel, Field
from typing import List, Optional, Dict, Any
from datetime import datetime
from enum import Enum


# ───────────────────────────────────────────────
# Enums
# ───────────────────────────────────────────────
class GameResult(str, Enum):
    WHITE_WIN = "1-0"
    BLACK_WIN = "0-1"
    DRAW = "1/2-1/2"
    UNKNOWN = "*"


class MoveClassification(str, Enum):
    BRILLIANT = "brilliant"
    GREAT = "great"
    BEST = "best"
    EXCELLENT = "excellent"
    GOOD = "good"
    INACCURACY = "inaccuracy"
    MISTAKE = "mistake"
    BLUNDER = "blunder"
    BOOK = "book"


class Phase(str, Enum):
    OPENING = "opening"
    MIDDLEGAME = "middlegame"
    ENDGAME = "endgame"


# ───────────────────────────────────────────────
# Auth Models
# ───────────────────────────────────────────────
class UserRegister(BaseModel):
    email: str
    password: str
    display_name: Optional[str] = None


class UserLogin(BaseModel):
    email: str
    password: str


class Token(BaseModel):
    access_token: str
    token_type: str = "bearer"
    expires_in: int


class UserProfile(BaseModel):
    uid: str
    email: str
    display_name: Optional[str] = None
    photo_url: Optional[str] = None
    rating: Optional[int] = 1500
    created_at: Optional[datetime] = None
    last_login: Optional[datetime] = None


# ───────────────────────────────────────────────
# Game Models
# ───────────────────────────────────────────────
class GameMetadata(BaseModel):
    event: Optional[str] = None
    site: Optional[str] = None
    date: Optional[str] = None
    round: Optional[str] = None
    white: str
    black: str
    result: GameResult = GameResult.UNKNOWN
    white_elo: Optional[int] = None
    black_elo: Optional[int] = None
    eco: Optional[str] = None  # Opening code
    opening_name: Optional[str] = None
    time_control: Optional[str] = None
    termination: Optional[str] = None


class MoveData(BaseModel):
    move_number: int
    san: str
    uci: str
    fen: str
    evaluation: Optional[float] = None  # Centipawns, positive = white advantage
    classification: Optional[MoveClassification] = None
    phase: Optional[Phase] = None
    best_move: Optional[str] = None
    best_eval: Optional[float] = None
    time_spent_ms: Optional[int] = None


class Game(BaseModel):
    id: Optional[str] = None
    user_id: str
    metadata: GameMetadata
    pgn: str
    moves: List[MoveData] = []
    accuracy_white: Optional[float] = None
    accuracy_black: Optional[float] = None
    analysis_status: str = "pending"  # pending, processing, completed, failed
    created_at: datetime = Field(default_factory=datetime.utcnow)
    analyzed_at: Optional[datetime] = None


class GameImportLichess(BaseModel):
    lichess_username: str
    max_games: int = 10


class GameImportPGN(BaseModel):
    pgn: str


# ───────────────────────────────────────────────
# Analysis Models
# ───────────────────────────────────────────────
class AnalysisRequest(BaseModel):
    game_id: str
    depth: Optional[int] = 18
    threads: Optional[int] = 4


class AnalysisResult(BaseModel):
    game_id: str
    moves: List[MoveData]
    accuracy_white: float
    accuracy_black: float
    key_moments: List[Dict[str, Any]] = []
    weaknesses: List[str] = []
    strengths: List[str] = []
    generated_at: datetime = Field(default_factory=datetime.utcnow)


# ───────────────────────────────────────────────
# Puzzle Models
# ───────────────────────────────────────────────
class Puzzle(BaseModel):
    id: Optional[str] = None
    user_id: str
    fen: str
    solution: List[str]
    difficulty: int = Field(..., ge=1, le=10)
    tags: List[str] = []
    source_game_id: Optional[str] = None
    source_move_number: Optional[int] = None
    created_at: datetime = Field(default_factory=datetime.utcnow)
    solved: bool = False
    attempts: int = 0


# ───────────────────────────────────────────────
# Study Plan Models
# ───────────────────────────────────────────────
class StudyPlanItem(BaseModel):
    id: str
    title: str
    description: str
    category: str  # opening, tactics, endgame, strategy
    difficulty: int = Field(..., ge=1, le=10)
    estimated_minutes: int
    completed: bool = False
    resources: List[str] = []


class StudyPlan(BaseModel):
    id: Optional[str] = None
    user_id: str
    title: str
    description: str
    items: List[StudyPlanItem] = []
    focus_areas: List[str] = []
    created_at: datetime = Field(default_factory=datetime.utcnow)
    updated_at: Optional[datetime] = None


# ───────────────────────────────────────────────
# Coaching / Feedback Models
# ───────────────────────────────────────────────
class CoachingMessage(BaseModel):
    id: Optional[str] = None
    user_id: str
    game_id: Optional[str] = None
    role: str  # user, coach
    content: str
    context: Optional[Dict[str, Any]] = None
    created_at: datetime = Field(default_factory=datetime.utcnow)


# ───────────────────────────────────────────────
# Progress Models
# ───────────────────────────────────────────────
class ProgressSnapshot(BaseModel):
    user_id: str
    date: datetime
    total_games: int
    average_accuracy: float
    puzzles_solved: int
    puzzles_attempted: int
    study_minutes: int
    rating_estimate: Optional[int] = None
    weaknesses_trend: Dict[str, float] = {}
    strengths_trend: Dict[str, float] = {}

