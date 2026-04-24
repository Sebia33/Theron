from fastapi import APIRouter, Depends
from typing import List, Optional
from datetime import datetime, timedelta
from app.models import ProgressSnapshot, UserProfile
from app.dependencies import get_current_user, get_firebase_service
from app.services.firebase_service import FirebaseService

router = APIRouter()


@router.get("/snapshot", response_model=ProgressSnapshot)
async def get_progress_snapshot(
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    """Get current progress snapshot for the user."""
    # Get all games
    games_query = firebase.db.collection("games").where("user_id", "==", user.uid).stream()
    games = [doc.to_dict() for doc in games_query]
    
    total_games = len(games)
    
    # Calculate average accuracy
    accuracies = []
    for game in games:
        if game.get("accuracy_white") is not None:
            accuracies.append(game["accuracy_white"])
        if game.get("accuracy_black") is not None:
            accuracies.append(game["accuracy_black"])
    
    average_accuracy = sum(accuracies) / len(accuracies) if accuracies else 0.0
    
    # Get puzzles stats
    puzzles_query = firebase.db.collection("puzzles").where("user_id", "==", user.uid).stream()
    puzzles = [doc.to_dict() for doc in puzzles_query]
    puzzles_solved = sum(1 for p in puzzles if p.get("solved", False))
    puzzles_attempted = sum(p.get("attempts", 0) for p in puzzles)
    
    # Get study minutes (from study plans)
    study_query = firebase.db.collection("study_plans").where("user_id", "==", user.uid).stream()
    study_minutes = 0
    for doc in study_query:
        data = doc.to_dict()
        for item in data.get("items", []):
            if item.get("completed", False):
                study_minutes += item.get("estimated_minutes", 0)
    
    # Calculate weaknesses and strengths trends
    weaknesses = {}
    strengths = {}
    
    for game in games:
        analysis = game.get("analysis", {})
        for weakness in analysis.get("weaknesses", []):
            weaknesses[weakness] = weaknesses.get(weakness, 0) + 1
        for strength in analysis.get("strengths", []):
            strengths[strength] = strengths.get(strength, 0) + 1
    
    # Normalize
    total_weaknesses = sum(weaknesses.values()) or 1
    total_strengths = sum(strengths.values()) or 1
    
    weaknesses_trend = {k: round(v / total_weaknesses * 100, 2) for k, v in weaknesses.items()}
    strengths_trend = {k: round(v / total_strengths * 100, 2) for k, v in strengths.items()}
    
    # Estimate rating based on accuracy
    rating_estimate = _estimate_rating(average_accuracy, user.rating)
    
    snapshot = ProgressSnapshot(
        user_id=user.uid,
        date=datetime.utcnow(),
        total_games=total_games,
        average_accuracy=round(average_accuracy, 2),
        puzzles_solved=puzzles_solved,
        puzzles_attempted=puzzles_attempted,
        study_minutes=study_minutes,
        rating_estimate=rating_estimate,
        weaknesses_trend=weaknesses_trend,
        strengths_trend=strengths_trend,
    )
    
    # Store snapshot
    firebase.db.collection("progress_snapshots").add(snapshot.model_dump(exclude_none=True))
    
    return snapshot


@router.get("/history", response_model=List[ProgressSnapshot])
async def get_progress_history(
    days: int = 30,
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    """Get progress history over time."""
    since = datetime.utcnow() - timedelta(days=days)
    
    query = (
        firebase.db.collection("progress_snapshots")
        .where("user_id", "==", user.uid)
        .where("date", ">=", since)
        .order_by("date")
        .stream()
    )
    
    snapshots = []
    for doc in query:
        data = doc.to_dict()
        data["id"] = doc.id
        snapshots.append(ProgressSnapshot(**data))
    
    return snapshots


@router.get("/stats")
async def get_detailed_stats(
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    """Get detailed statistics for the user."""
    # Games by result
    games_query = firebase.db.collection("games").where("user_id", "==", user.uid).stream()
    games = [doc.to_dict() for doc in games_query]
    
    wins = sum(1 for g in games if _is_win(g, user.uid))
    losses = sum(1 for g in games if _is_loss(g, user.uid))
    draws = sum(1 for g in games if _is_draw(g))
    
    # Accuracy by phase
    opening_acc = []
    middlegame_acc = []
    endgame_acc = []
    
    for game in games:
        moves = game.get("moves", [])
        for move in moves:
            phase = move.get("phase", "middlegame")
            # This is simplified - in reality you'd track which color the user played
            if phase == "opening":
                opening_acc.append(move.get("evaluation", 0))
            elif phase == "middlegame":
                middlegame_acc.append(move.get("evaluation", 0))
            else:
                endgame_acc.append(move.get("evaluation", 0))
    
    return {
        "total_games": len(games),
        "wins": wins,
        "losses": losses,
        "draws": draws,
        "win_rate": round(wins / len(games) * 100, 2) if games else 0,
        "average_accuracy": round(
            sum(m.get("accuracy_white", 0) + m.get("accuracy_black", 0) 
                for m in games) / (len(games) * 2), 2
        ) if games else 0,
        "phase_performance": {
            "opening": round(sum(opening_acc) / len(opening_acc), 2) if opening_acc else 0,
            "middlegame": round(sum(middlegame_acc) / len(middlegame_acc), 2) if middlegame_acc else 0,
            "endgame": round(sum(endgame_acc) / len(endgame_acc), 2) if endgame_acc else 0,
        },
        "recent_form": _calculate_recent_form(games),
    }


def _is_win(game: dict, user_id: str) -> bool:
    """Check if the user won the game."""
    result = game.get("metadata", {}).get("result", "*")
    # Simplified - assumes user is white for now
    return result == "1-0"


def _is_loss(game: dict, user_id: str) -> bool:
    """Check if the user lost the game."""
    result = game.get("metadata", {}).get("result", "*")
    return result == "0-1"


def _is_draw(game: dict) -> bool:
    """Check if the game was a draw."""
    result = game.get("metadata", {}).get("result", "*")
    return result == "1/2-1/2"


def _estimate_rating(accuracy: float, current_rating: Optional[int]) -> int:
    """Estimate rating based on accuracy."""
    if accuracy >= 95:
        base = 2200
    elif accuracy >= 90:
        base = 2000
    elif accuracy >= 85:
        base = 1800
    elif accuracy >= 80:
        base = 1600
    elif accuracy >= 70:
        base = 1400
    elif accuracy >= 60:
        base = 1200
    else:
        base = 1000
    
    if current_rating:
        # Weighted average with current rating
        return int(0.7 * current_rating + 0.3 * base)
    return base


def _calculate_recent_form(games: list) -> list:
    """Calculate recent form (last 10 games)."""
    recent = sorted(games, key=lambda x: x.get("created_at", ""), reverse=True)[:10]
    form = []
    for game in recent:
        result = game.get("metadata", {}).get("result", "*")
        if result == "1-0":
            form.append("W")
        elif result == "0-1":
            form.append("L")
        elif result == "1/2-1/2":
            form.append("D")
        else:
            form.append("?")
    return form

