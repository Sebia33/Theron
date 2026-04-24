import asyncio
import os
import re
from typing import Optional, List, Dict, Tuple
from app.config import get_settings


class StockfishService:
    def __init__(self):
        self.settings = get_settings()
        self.stockfish_path = self.settings.STOCKFISH_PATH
        self.default_depth = self.settings.STOCKFISH_DEPTH
        self.default_threads = self.settings.STOCKFISH_THREADS
        self._process: Optional[asyncio.subprocess.Process] = None
        self._lock = asyncio.Lock()

    async def _ensure_running(self):
        async with self._lock:
            if self._process is None or self._process.returncode is not None:
                self._process = await asyncio.create_subprocess_exec(
                    self.stockfish_path,
                    stdin=asyncio.subprocess.PIPE,
                    stdout=asyncio.subprocess.PIPE,
                    stderr=asyncio.subprocess.PIPE,
                )
                await self._send_command("uci")
                await self._wait_for("uciok")
                await self._send_command(f"setoption name Threads value {self.default_threads}")
                await self._send_command("isready")
                await self._wait_for("readyok")

    async def _send_command(self, command: str):
        if self._process and self._process.stdin:
            self._process.stdin.write(f"{command}\n".encode())
            await self._process.stdin.drain()

    async def _read_line(self) -> str:
        if self._process and self._process.stdout:
            line = await self._process.stdout.readline()
            return line.decode().strip()
        return ""

    async def _wait_for(self, target: str, timeout: float = 10.0) -> List[str]:
        lines = []
        try:
            while True:
                line = await asyncio.wait_for(self._read_line(), timeout=timeout)
                lines.append(line)
                if target in line:
                    break
                if "error" in line.lower():
                    break
        except asyncio.TimeoutError:
            pass
        return lines

    async def evaluate_position(self, fen: str, depth: Optional[int] = None, time_ms: Optional[int] = None) -> Dict:
        await self._ensure_running()
        depth = depth or self.default_depth

        await self._send_command("ucinewgame")
        await self._send_command(f"position fen {fen}")
        
        if time_ms:
            await self._send_command(f"go movetime {time_ms}")
        else:
            await self._send_command(f"go depth {depth}")

        lines = await self._wait_for("bestmove", timeout=60.0)
        
        # Parse evaluation from info lines
        eval_score = 0.0
        best_move = ""
        pv = []
        
        for line in lines:
            if line.startswith("bestmove"):
                parts = line.split()
                if len(parts) >= 2:
                    best_move = parts[1]
            elif "info" in line and "score" in line:
                score_match = re.search(r"score (cp|mate) (-?\d+)", line)
                if score_match:
                    score_type = score_match.group(1)
                    score_value = int(score_match.group(2))
                    if score_type == "cp":
                        eval_score = score_value / 100.0
                    elif score_type == "mate":
                        eval_score = 100.0 if score_value > 0 else -100.0
                
                # Extract PV (principal variation)
                pv_match = re.search(r"pv ((?:[a-h][1-8][a-h][1-8][qrnb]?\s?)+)", line)
                if pv_match:
                    pv = pv_match.group(1).strip().split()

        return {
            "fen": fen,
            "evaluation": eval_score,
            "best_move": best_move,
            "pv": pv,
            "depth": depth,
        }

    async def get_best_move(self, fen: str, time_ms: int = 1000) -> str:
        result = await self.evaluate_position(fen, time_ms=time_ms)
        return result.get("best_move", "")

    async def analyze_move(self, fen_before: str, move_uci: str, depth: Optional[int] = None) -> Dict:
        """Analyze a single move: evaluate position before, get best move, classify."""
        # Evaluate position before the move
        before = await self.evaluate_position(fen_before, depth=depth)
        
        # Play the move and evaluate resulting position
        # We need to send the move to Stockfish and evaluate
        await self._ensure_running()
        await self._send_command("ucinewgame")
        await self._send_command(f"position fen {fen_before} moves {move_uci}")
        await self._send_command(f"go depth {depth or self.default_depth}")
        lines = await self._wait_for("bestmove", timeout=60.0)
        
        eval_after = 0.0
        for line in lines:
            if "info" in line and "score" in line:
                score_match = re.search(r"score (cp|mate) (-?\d+)", line)
                if score_match:
                    score_type = score_match.group(1)
                    score_value = int(score_match.group(2))
                    if score_type == "cp":
                        eval_after = score_value / 100.0
                    elif score_type == "mate":
                        eval_after = 100.0 if score_value > 0 else -100.0
        
        # Calculate evaluation difference
        eval_diff = abs(eval_after - before["evaluation"])
        
        return {
            "fen_before": fen_before,
            "move_uci": move_uci,
            "eval_before": before["evaluation"],
            "eval_after": eval_after,
            "eval_diff": eval_diff,
            "best_move": before["best_move"],
            "classification": self._classify_move(eval_diff, before["evaluation"], eval_after),
        }

    def _classify_move(self, eval_diff: float, eval_before: float, eval_after: float) -> str:
        """Classify move based on evaluation drop."""
        # Determine if player is white or black based on eval sign convention
        # Positive = White advantage, Negative = Black advantage
        # If eval_before was positive (white advantage) and eval_after dropped, white made a bad move
        # If eval_before was negative (black advantage) and eval_after increased (less negative), black made a bad move
        
        sign_change = (eval_before > 0 and eval_after < eval_before) or (eval_before < 0 and eval_after > eval_before)
        
        if not sign_change and eval_diff < 0.3:
            return "book" if eval_diff < 0.1 else "good"
        
        if eval_diff < 0.5:
            return "good"
        elif eval_diff < 1.0:
            return "inaccuracy"
        elif eval_diff < 2.0:
            return "mistake"
        else:
            return "blunder"

    async def close(self):
        async with self._lock:
            if self._process:
                await self._send_command("quit")
                try:
                    await asyncio.wait_for(self._process.wait(), timeout=2.0)
                except asyncio.TimeoutError:
                    self._process.kill()
                self._process = None

    async def __aenter__(self):
        return self

    async def __aexit__(self, exc_type, exc_val, exc_tb):
        await self.close()

