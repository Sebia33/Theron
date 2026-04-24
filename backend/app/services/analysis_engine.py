import chess
import chess.pgn
import io
from typing import List, Dict, Any, Optional
from app.models import Game, MoveData, MoveClassification, Phase, AnalysisResult
from app.services.stockfish_service import StockfishService
from datetime import datetime


class AnalysisEngine:
    def __init__(self, stockfish: StockfishService):
        self.stockfish = stockfish

    async def analyze_game(self, game: Game, depth: int = 18) -> AnalysisResult:
        """Perform full move-by-move analysis of a game."""
        analyzed_moves: List[MoveData] = []
        board = chess.Board()
        
        # Parse game to get starting position and move sequence
        pgn_io = io.StringIO(game.pgn)
        chess_game = chess.pgn.read_game(pgn_io)
        
        if chess_game is None:
            raise ValueError("Invalid PGN")
        
        # Get starting position (after any initial moves in variations)
        node = chess_game
        move_number = 1
        
        # Track key moments (big evaluation swings)
        key_moments: List[Dict[str, Any]] = []
        prev_eval = 0.0
        
        # Opening detection: first ~10 moves
        opening_moves = 10
        
        while node.variations:
            next_node = node.variation(0)
            san = board.san(next_node.move)
            uci = next_node.move.uci()
            fen_before = board.fen()
            
            # Analyze the position before the move
            analysis = await self.stockfish.analyze_move(fen_before, uci, depth=depth)
            
            board.push(next_node.move)
            fen_after = board.fen()
            
            # Determine phase
            phase = self._detect_phase(board, move_number, opening_moves)
            
            # Classify move more precisely
            classification = self._refine_classification(
                analysis["classification"],
                analysis["eval_before"],
                analysis["eval_after"],
                analysis["eval_diff"],
                board,
                next_node.move,
            )
            
            move_data = MoveData(
                move_number=move_number,
                san=san,
                uci=uci,
                fen=fen_after,
                evaluation=analysis["eval_after"],
                classification=classification,
                phase=phase,
                best_move=analysis["best_move"],
                best_eval=analysis["eval_before"] if analysis["best_move"] == uci else analysis["eval_before"],
            )
            analyzed_moves.append(move_data)
            
            # Detect key moments (evaluation swing > 1.5)
            if analysis["eval_diff"] >= 1.5:
                key_moments.append({
                    "move_number": move_number,
                    "san": san,
                    "classification": classification,
                    "eval_before": analysis["eval_before"],
                    "eval_after": analysis["eval_after"],
                    "best_move": analysis["best_move"],
                })
            
            prev_eval = analysis["eval_after"]
            move_number += 1
            node = next_node
        
        # Calculate accuracies
        white_moves = [m for m in analyzed_moves if m.move_number % 2 == 1]
        black_moves = [m for m in analyzed_moves if m.move_number % 2 == 0]
        
        accuracy_white = self._calculate_accuracy(white_moves)
        accuracy_black = self._calculate_accuracy(black_moves)
        
        # Detect weaknesses
        weaknesses = self._detect_weaknesses(analyzed_moves)
        strengths = self._detect_strengths(analyzed_moves)
        
        return AnalysisResult(
            game_id=game.id or "",
            moves=analyzed_moves,
            accuracy_white=accuracy_white,
            accuracy_black=accuracy_black,
            key_moments=key_moments,
            weaknesses=weaknesses,
            strengths=strengths,
            generated_at=datetime.utcnow(),
        )

    def _detect_phase(self, board: chess.Board, move_number: int, opening_moves: int) -> Phase:
        """Detect game phase based on piece count and move number."""
        if move_number <= opening_moves:
            return Phase.OPENING
        
        # Endgame: few pieces remaining
        total_pieces = len(board.piece_map())
        queens = len(board.pieces(chess.QUEEN, chess.WHITE)) + len(board.pieces(chess.QUEEN, chess.BLACK))
        
        if total_pieces <= 10 or (queens == 0 and total_pieces <= 14):
            return Phase.ENDGAME
        
        return Phase.MIDDLEGAME

    def _refine_classification(
        self,
        base_class: str,
        eval_before: float,
        eval_after: float,
        eval_diff: float,
        board: chess.Board,
        move: chess.Move,
    ) -> MoveClassification:
        """Refine move classification with additional heuristics."""
        # If best move was played
        if eval_diff < 0.1:
            # Check if it was a difficult position
            if abs(eval_before) > 3.0:
                return MoveClassification.GREAT
            return MoveClassification.BEST
        
        if base_class == "good":
            return MoveClassification.GOOD
        if base_class == "inaccuracy":
            return MoveClassification.INACCURACY
        if base_class == "mistake":
            return MoveClassification.MISTAKE
        if base_class == "blunder":
            return MoveClassification.BLUNDER
        
        return MoveClassification.GOOD

    def _calculate_accuracy(self, moves: List[MoveData]) -> float:
        """Calculate accuracy percentage based on move classifications."""
        if not moves:
            return 0.0
        
        weights = {
            MoveClassification.BRILLIANT: 1.0,
            MoveClassification.GREAT: 1.0,
            MoveClassification.BEST: 1.0,
            MoveClassification.EXCELLENT: 0.95,
            MoveClassification.GOOD: 0.85,
            MoveClassification.BOOK: 0.9,
            MoveClassification.INACCURACY: 0.6,
            MoveClassification.MISTAKE: 0.3,
            MoveClassification.BLUNDER: 0.0,
        }
        
        total = sum(weights.get(m.classification, 0.5) for m in moves)
        return round((total / len(moves)) * 100, 1)

    def _detect_weaknesses(self, moves: List[MoveData]) -> List[str]:
        """Identify recurring weakness patterns."""
        weaknesses = []
        
        phase_errors = {"opening": 0, "middlegame": 0, "endgame": 0}
        for m in moves:
            if m.classification in [MoveClassification.MISTAKE, MoveClassification.BLUNDER]:
                if m.phase:
                    phase_errors[m.phase.value] += 1
        
        if phase_errors["opening"] >= 2:
            weaknesses.append("opening")
        if phase_errors["middlegame"] >= 3:
            weaknesses.append("tactics")
        if phase_errors["endgame"] >= 2:
            weaknesses.append("endgame")
        
        # Check for time trouble patterns (if time data available)
        # Check for material imbalance mistakes
        
        return weaknesses if weaknesses else ["general_accuracy"]

    def _detect_strengths(self, moves: List[MoveData]) -> List[str]:
        """Identify player strengths."""
        strengths = []
        
        phase_good = {"opening": 0, "middlegame": 0, "endgame": 0}
        for m in moves:
            if m.classification in [MoveClassification.BEST, MoveClassification.GREAT, MoveClassification.EXCELLENT]:
                if m.phase:
                    phase_good[m.phase.value] += 1
        
        if phase_good["opening"] >= 5:
            strengths.append("opening_preparation")
        if phase_good["middlegame"] >= 5:
            strengths.append("positional_play")
        if phase_good["endgame"] >= 3:
            strengths.append("endgame_technique")
        
        return strengths

    async def generate_puzzles(self, analysis: AnalysisResult, user_id: str, max_puzzles: int = 5) -> List[Dict[str, Any]]:
        """Generate puzzles from mistakes in the analysis."""
        puzzles = []
        from app.models import Puzzle
        
        mistakes = [m for m in analysis.moves if m.classification in [MoveClassification.MISTAKE, MoveClassification.BLUNDER]]
        
        for i, move in enumerate(mistakes[:max_puzzles]):
            # Get position before the mistake
            board = chess.Board(move.fen)
            # Undo one half-move to get the position to solve from
            # Actually, we want the position after the opponent's move, before our mistake
            # The FEN in move is after the move was played, so we need to re-parse
            
            puzzle = {
                "id": f"{analysis.game_id}_p{i}",
                "user_id": user_id,
                "fen": move.fen,
                "solution": [move.best_move] if move.best_move else [],
                "difficulty": 5 if move.classification == MoveClassification.MISTAKE else 8,
                "tags": [move.phase.value, move.classification.value] if move.phase else [],
                "source_game_id": analysis.game_id,
                "source_move_number": move.move_number,
            }
            puzzles.append(puzzle)
        
        return puzzles
