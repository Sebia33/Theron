from fastapi import APIRouter, Depends, HTTPException, status
from typing import List
from app.models import CoachingMessage, UserProfile
from app.dependencies import get_current_user, get_firebase_service
from app.services.firebase_service import FirebaseService
from datetime import datetime

router = APIRouter()


@router.post("/chat", response_model=CoachingMessage)
async def send_coaching_message(
    message: CoachingMessage,
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    """Send a message to the AI coach and get a response."""
    message.user_id = user.uid
    message.role = "user"
    message.created_at = datetime.utcnow()
    
    # Store user message
    firebase.db.collection("coaching_messages").add(message.model_dump(exclude_none=True))
    
    # Generate AI response (placeholder for LLM integration)
    ai_response = _generate_coaching_response(message, user)
    ai_message = CoachingMessage(
        user_id=user.uid,
        game_id=message.game_id,
        role="coach",
        content=ai_response,
        context=message.context,
        created_at=datetime.utcnow(),
    )
    
    # Store AI response
    firebase.db.collection("coaching_messages").add(ai_message.model_dump(exclude_none=True))
    
    return ai_message


@router.get("/chat/history", response_model=List[CoachingMessage])
async def get_chat_history(
    game_id: str = None,
    limit: int = 50,
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    """Get coaching chat history for a user or specific game."""
    query = firebase.db.collection("coaching_messages").where("user_id", "==", user.uid)
    
    if game_id:
        query = query.where("game_id", "==", game_id)
    
    docs = query.order_by("created_at", direction="DESCENDING").limit(limit).stream()
    
    messages = []
    for doc in docs:
        data = doc.to_dict()
        data["id"] = doc.id
        messages.append(CoachingMessage(**data))
    
    return messages


@router.post("/explain-move")
async def explain_move(
    game_id: str,
    move_number: int,
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    """Get a natural language explanation of a specific move."""
    game_doc = firebase.db.collection("games").document(game_id).get()
    if not game_doc.exists:
        raise HTTPException(status_code=404, detail="Game not found")
    
    game_data = game_doc.to_dict()
    if game_data.get("user_id") != user.uid:
        raise HTTPException(status_code=403, detail="Not authorized")
    
    moves = game_data.get("moves", [])
    if move_number >= len(moves):
        raise HTTPException(status_code=400, detail="Invalid move number")
    
    move = moves[move_number]
    explanation = _generate_move_explanation(move, game_data)
    
    return {
        "move_number": move_number,
        "move": move,
        "explanation": explanation,
    }


def _generate_coaching_response(message: CoachingMessage, user: UserProfile) -> str:
    """Generate AI coaching response (placeholder for LLM integration)."""
    content = message.content.lower()
    
    if "opening" in content:
        return (
            f"Hi {user.display_name or 'there'}! Let's look at your opening play. "
            "I notice you sometimes delay piece development. Try to get your knights and bishops "
            "out in the first 6-8 moves, and don't move the same piece twice unless necessary. "
            "Would you like me to suggest some opening lines to study?"
        )
    elif "tactic" in content or "puzzle" in content:
        return (
            "Tactics are the foundation of chess strength! I recommend practicing 10-15 puzzles daily. "
            "Focus on pattern recognition: forks, pins, skewers, and discovered attacks. "
            "I've generated some puzzles from your recent games in the Puzzles section."
        )
    elif "endgame" in content:
        return (
            "Endgames require precise calculation. Key principles: activate your king, create passed pawns, "
            "and know basic checkmates (K+Q vs K, K+R vs K). I can create a custom endgame study plan for you!"
        )
    elif "blunder" in content or "mistake" in content:
        return (
            "Everyone blunders! The key is reducing their frequency. Before every move, ask yourself: "
            "'What does my opponent want to do?' and 'Are any of my pieces undefended?' "
            "Try the 10-second rule: spend at least 10 seconds on every move, even 'obvious' ones."
        )
    else:
        return (
            f"Hello {user.display_name or 'champion'}! I'm your Theron Chess Coach. "
            "I can help you analyze games, explain moves, suggest openings, or create study plans. "
            "What would you like to work on today?"
        )


def _generate_move_explanation(move: dict, game_data: dict) -> str:
    """Generate explanation for a specific move."""
    classification = move.get("classification", "")
    san = move.get("san", "")
    
    explanations = {
        "blunder": f"{san} is a blunder because it loses significant material or allows a decisive attack. Always double-check for opponent threats before committing.",
        "mistake": f"{san} is a mistake that gives your opponent a clear advantage. Consider the alternative {move.get('best_move', '...')} for a better position.",
        "inaccuracy": f"{san} is an inaccuracy. While not losing immediately, it makes your position harder to play. {move.get('best_move', '...')} was more precise.",
        "best": f"{san} is the best move in this position! Excellent calculation.",
        "excellent": f"{san} is an excellent move that maintains or improves your position.",
        "good": f"{san} is a good, solid move.",
        "book": f"{san} is a well-known opening move. You're following established theory.",
    }
    
    return explanations.get(classification, f"{san} - this move changes the evaluation by {move.get('evaluation', 0):.2f} centipawns.")

