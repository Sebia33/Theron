from fastapi import APIRouter, Depends, HTTPException, BackgroundTasks, status
from typing import List
from app.models import Game, GameImportLichess, GameImportPGN, GameMetadata, UserProfile
from app.dependencies import get_current_user, get_firebase_service
from app.services.firebase_service import FirebaseService
from app.services.lichess_service import LichessService
from app.services.analysis_engine import AnalysisEngine
from app.config import get_settings

router = APIRouter()


@router.get("/", response_model=List[Game])
async def list_games(
    limit: int = 20,
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    return firebase.get_user_games(user.uid, limit=limit)


@router.get("/{game_id}", response_model=Game)
async def get_game(
    game_id: str,
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    game = firebase.get_game(game_id)
    if not game or game.user_id != user.uid:
        raise HTTPException(status_code=404, detail="Game not found")
    return game


@router.post("/import/lichess")
async def import_lichess_games(
    import_data: GameImportLichess,
    background_tasks: BackgroundTasks,
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    service = LichessService()
    try:
        games_data = await service.fetch_user_games(
            import_data.lichess_username, max_games=import_data.max_games
        )
    except Exception as e:
        raise HTTPException(status_code=400, detail=f"Lichess import failed: {str(e)}")

    imported_ids = []
    for game_data in games_data:
        game = Game(
            user_id=user.uid,
            metadata=game_data["metadata"],
            pgn=game_data["pgn"],
            analysis_status="pending",
        )
        game_id = firebase.save_game(game)
        imported_ids.append(game_id)
        background_tasks.add_task(analyze_game_async, game_id, firebase)

    return {"imported": len(imported_ids), "game_ids": imported_ids}


@router.post("/import/pgn")
async def import_pgn(
    import_data: GameImportPGN,
    background_tasks: BackgroundTasks,
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    import chess.pgn
    import io

    pgn_io = io.StringIO(import_data.pgn)
    game_headers = chess.pgn.read_headers(pgn_io)
    if not game_headers:
        raise HTTPException(status_code=400, detail="Invalid PGN")

    metadata = GameMetadata(
        white=game_headers.get("White", "Unknown"),
        black=game_headers.get("Black", "Unknown"),
        result=game_headers.get("Result", "*"),
        white_elo=int(game_headers["WhiteElo"]) if "WhiteElo" in game_headers else None,
        black_elo=int(game_headers["BlackElo"]) if "BlackElo" in game_headers else None,
        eco=game_headers.get("ECO"),
        opening_name=game_headers.get("Opening"),
        event=game_headers.get("Event"),
        date=game_headers.get("Date"),
        time_control=game_headers.get("TimeControl"),
    )

    game = Game(
        user_id=user.uid,
        metadata=metadata,
        pgn=import_data.pgn,
        analysis_status="pending",
    )
    game_id = firebase.save_game(game)
    background_tasks.add_task(analyze_game_async, game_id, firebase)

    return {"game_id": game_id, "status": "imported"}


@router.delete("/{game_id}")
async def delete_game(
    game_id: str,
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    game = firebase.get_game(game_id)
    if not game or game.user_id != user.uid:
        raise HTTPException(status_code=404, detail="Game not found")
    firebase.delete_game(game_id)
    return {"status": "deleted"}


def analyze_game_async(game_id: str, firebase: FirebaseService):
    """Background task to analyze a game."""
    settings = get_settings()
    engine = AnalysisEngine(stockfish_path=settings.STOCKFISH_PATH)
    try:
        firebase.update_game_analysis_status(game_id, "processing")
        result = engine.analyze_game(game_id, firebase)
        if result:
            firebase.save_analysis(game_id, result)
    except Exception as e:
        firebase.update_game_analysis_status(game_id, "failed")
        print(f"Analysis failed for {game_id}: {e}")
    finally:
        engine.close()

