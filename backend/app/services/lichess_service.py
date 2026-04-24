import httpx
import chess.pgn
import io
from typing import List, Optional, Dict, Any
from app.config import get_settings
from app.models import Game, GameMetadata, MoveData
from datetime import datetime


class LichessService:
    def __init__(self):
        self.settings = get_settings()
        self.base_url = self.settings.LICHESS_API_URL
        self.client = httpx.AsyncClient(timeout=30.0)

    async def fetch_user_games(
        self,
        username: str,
        max_games: int = 10,
        perf_type: Optional[str] = None,  # bullet, blitz, rapid, classical
        since: Optional[int] = None,  # timestamp in ms
        until: Optional[int] = None,
    ) -> List[Game]:
        """Fetch games from Lichess API."""
        url = f"{self.base_url}/games/user/{username}"
        params = {
            "max": max_games,
            "pgnInJson": "false",
            "clocks": "false",
            "evals": "false",
            "opening": "true",
        }
        if perf_type:
            params["perfType"] = perf_type
        if since:
            params["since"] = since
        if until:
            params["until"] = until

        headers = {
            "Accept": "application/x-chess-pgn",
            "User-Agent": "TheronChessAI/1.0"
        }

        response = await self.client.get(url, params=params, headers=headers)
        response.raise_for_status()

        pgn_text = response.text
        return self._parse_pgn_games(pgn_text, user_id=f"lichess_{username}")

    def _parse_pgn_games(self, pgn_text: str, user_id: str) -> List[Game]:
        """Parse PGN text into Game models."""
        games = []
        pgn_io = io.StringIO(pgn_text)
        
        while True:
            game = chess.pgn.read_game(pgn_io)
            if game is None:
                break
            
            headers = game.headers
            metadata = GameMetadata(
                event=headers.get("Event"),
                site=headers.get("Site"),
                date=headers.get("Date"),
                round=headers.get("Round"),
                white=headers.get("White", "Unknown"),
                black=headers.get("Black", "Unknown"),
                result=headers.get("Result", "*"),
                white_elo=int(headers.get("WhiteElo", 0)) or None,
                black_elo=int(headers.get("BlackElo", 0)) or None,
                eco=headers.get("ECO"),
                opening_name=headers.get("Opening"),
                time_control=headers.get("TimeControl"),
                termination=headers.get("Termination"),
            )
            
            # Generate PGN string for this game
            exporter = chess.pgn.StringExporter(headers=True, variations=False, comments=False)
            pgn_str = game.accept(exporter)
            
            # Extract moves
            moves = []
            board = game.board()
            node = game
            move_num = 1
            
            while node.variations:
                next_node = node.variation(0)
                san = board.san(next_node.move)
                uci = next_node.move.uci()
                board.push(next_node.move)
                
                moves.append(MoveData(
                    move_number=move_num,
                    san=san,
                    uci=uci,
                    fen=board.fen(),
                ))
                
                move_num += 1
                node = next_node
            
            games.append(Game(
                user_id=user_id,
                metadata=metadata,
                pgn=pgn_str,
                moves=moves,
                analysis_status="pending",
                created_at=datetime.utcnow(),
            ))
        
        return games

    def parse_single_pgn(self, pgn_text: str, user_id: str) -> List[Game]:
        """Parse a single or multiple PGNs from text."""
        return self._parse_pgn_games(pgn_text, user_id)

    async def get_user_profile(self, username: str) -> Dict[str, Any]:
        """Fetch public Lichess user profile."""
        url = f"{self.base_url}/user/{username}"
        headers = {"Accept": "application/json", "User-Agent": "TheronChessAI/1.0"}
        response = await self.client.get(url, headers=headers)
        response.raise_for_status()
        return response.json()

    async def close(self):
        await self.client.aclose()

    async def __aenter__(self):
        return self

    async def __aexit__(self, exc_type, exc_val, exc_tb):
        await self.close()

