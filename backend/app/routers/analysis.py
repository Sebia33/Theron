from fastapi import APIRouter, Depends, HTTPException, BackgroundTasks
from app.models import AnalysisRequest, AnalysisResult, UserProfile
from app.dependencies import get_current_user, get_firebase_service
from app.services.firebase_service import FirebaseService
from app.services.analysis_engine import AnalysisEngine
from app.config import get_settings

router = APIRouter()


@router.get("/game/{game_id}")
async def get_game_analysis(
    game_id: str,
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    game = firebase.get_game(game_id)
    if not game or game.user_id != user.uid:
        raise HTTPException(status_code=404, detail="Game not found")

    analysis = firebase.get_analysis(game_id)
    if not analysis:
        return {"status": "pending", "game_id": game_id}
    return analysis


@router.post("/game/{game_id}/trigger")
async def trigger_analysis(
    game_id: str,
    background_tasks: BackgroundTasks,
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    game = firebase.get_game(game_id)
    if not game or game.user_id != user.uid:
        raise HTTPException(status_code=404, detail="Game not found")

    if game.analysis_status == "processing":
        return {"status": "already_processing", "game_id": game_id}

    firebase.update_game_analysis_status(game_id, "processing")
    background_tasks.add_task(run_analysis_task, game_id)
    return {"status": "started", "game_id": game_id}


def run_analysis_task(game_id: str):
    settings = get_settings()
    firebase = FirebaseService()
    engine = AnalysisEngine(stockfish_path=settings.STOCKFISH_PATH)
    try:
        result = engine.analyze_game(game_id, firebase)
        if result:
            firebase.save_analysis(game_id, result)
    except Exception as e:
        firebase.update_game_analysis_status(game_id, "failed")
        print(f"Analysis task failed: {e}")
    finally:
        engine.close()


@router.get("/game/{game_id}/report")
async def get_analysis_report(
    game_id: str,
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    game = firebase.get_game(game_id)
    if not game or game.user_id != user.uid:
        raise HTTPException(status_code=404, detail="Game not found")

    analysis = firebase.get_analysis(game_id)
    if not analysis:
        raise HTTPException(status_code=404, detail="Analysis not available")

    # Generate human-readable report
    report = {
        "game_info": {
            "white": game.metadata.white,
            "black": game.metadata.black,
            "result": game.metadata.result,
            "opening": game.metadata.opening_name or game.metadata.eco,
        },
        "accuracy": {
            "white": analysis.accuracy_white,
            "black": analysis.accuracy_black,
        },
        "total_moves": len(analysis.moves),
        "key_moments": analysis.key_moments,
        "weaknesses": analysis.weaknesses,
        "strengths": analysis.strengths,
    }
    return report

