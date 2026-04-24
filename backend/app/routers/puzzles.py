from fastapi import APIRouter, Depends, HTTPException
from typing import List
from app.models import Puzzle, UserProfile
from app.dependencies import get_current_user, get_firebase_service
from app.services.firebase_service import FirebaseService

router = APIRouter()


@router.get("/", response_model=List[Puzzle])
async def list_puzzles(
    limit: int = 20,
    difficulty: int = None,
    tag: str = None,
    unsolved_only: bool = False,
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    return firebase.get_user_puzzles(
        user.uid, limit=limit, difficulty=difficulty, tag=tag, unsolved_only=unsolved_only
    )


@router.get("/daily", response_model=Puzzle)
async def get_daily_puzzle(
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    puzzle = firebase.get_daily_puzzle(user.uid)
    if not puzzle:
        raise HTTPException(status_code=404, detail="No daily puzzle available")
    return puzzle


@router.post("/{puzzle_id}/attempt")
async def attempt_puzzle(
    puzzle_id: str,
    moves: List[str],
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    puzzle = firebase.get_puzzle(puzzle_id)
    if not puzzle or puzzle.user_id != user.uid:
        raise HTTPException(status_code=404, detail="Puzzle not found")

    correct = moves == puzzle.solution
    firebase.update_puzzle_attempt(puzzle_id, solved=correct)

    return {
        "correct": correct,
        "your_moves": moves,
        "solution": puzzle.solution,
        "message": "Correct!" if correct else "Keep trying!",
    }


@router.get("/{puzzle_id}/hint")
async def get_hint(
    puzzle_id: str,
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    puzzle = firebase.get_puzzle(puzzle_id)
    if not puzzle or puzzle.user_id != user.uid:
        raise HTTPException(status_code=404, detail="Puzzle not found")

    if not puzzle.solution:
        return {"hint": "No hint available"}

    first_move = puzzle.solution[0]
    return {"hint": f"Look for a move starting with {first_move[:2]}"}

