import os
import json
from typing import Dict, Any, Optional
from datetime import datetime
from app.models import CoachingMessage, UserProfile, MoveData


class AICoachService:
    """
    AI Coaching service with natural language explanations.
    Can use OpenAI/Anthropic API or local rule-based fallback.
    """

    def __init__(self, api_key: Optional[str] = None, use_llm: bool = False):
        self.api_key = api_key or os.getenv("OPENAI_API_KEY")
        self.use_llm = use_llm and self.api_key is not None
        self.conversation_history: Dict[str, list] = {}

    async def explain_move(
        self,
        move: MoveData,
        game_context: Dict[str, Any],
        user: UserProfile,
    ) -> str:
        """Generate a natural language explanation for a specific move."""
        if self.use_llm:
            return await self._llm_explain_move(move, game_context, user)
        return self._rule_based_explain_move(move, game_context, user)

    async def answer_question(
        self,
        question: str,
        user: UserProfile,
        game_context: Optional[Dict[str, Any]] = None,
    ) -> str:
        """Answer a chess-related question from the user."""
        if self.use_llm:
            return await self._llm_answer(question, user, game_context)
        return self._rule_based_answer(question, user, game_context)

    async def generate_study_advice(
        self,
        weaknesses: list,
        strengths: list,
        recent_games: list,
        user: UserProfile,
    ) -> str:
        """Generate personalized study advice."""
        if self.use_llm:
            return await self._llm_study_advice(weaknesses, strengths, recent_games, user)
        return self._rule_based_study_advice(weaknesses, strengths, recent_games, user)

    async def _llm_explain_move(
        self,
        move: MoveData,
        game_context: Dict[str, Any],
        user: UserProfile,
    ) -> str:
        """Use LLM to explain a move."""
        try:
            import openai
            client = openai.AsyncOpenAI(api_key=self.api_key)

            prompt = self._build_move_explanation_prompt(move, game_context, user)

            response = await client.chat.completions.create(
                model="gpt-4",
                messages=[
                    {
                        "role": "system",
                        "content": (
                            "You are Theron, an expert chess coach. Explain moves clearly "
                            "and concisely. Use chess terminology but keep it accessible."
                        ),
                    },
                    {"role": "user", "content": prompt},
                ],
                max_tokens=200,
                temperature=0.7,
            )
            return response.choices[0].message.content
        except Exception as e:
            return self._rule_based_explain_move(move, game_context, user)

    def _rule_based_explain_move(
        self,
        move: MoveData,
        game_context: Dict[str, Any],
        user: UserProfile,
    ) -> str:
        """Rule-based move explanation fallback."""
        classification = move.classification
        san = move.san
        best = move.best_move or "..."
        eval_after = move.evaluation or 0

        explanations = {
            "blunder": (
                f"Ouch! {san} is a serious blunder. This move significantly worsens your position. "
                f"The correct move was {best}, which would have kept the position roughly equal. "
                f"Always look for your opponent's threats before moving!"
            ),
            "mistake": (
                f"{san} is a mistake that gives your opponent a clear advantage. "
                f"Consider {best} instead for a better position. "
                f"Take more time to calculate forcing variations in this type of position."
            ),
            "inaccuracy": (
                f"{san} is imprecise. While not immediately losing, it makes your position harder to play. "
                f"{best} was the more accurate continuation. "
                f"Look for moves that improve your piece activity or restrict your opponent."
            ),
            "best": (
                f"Excellent! {san} is the best move in this position. "
                f"You found the strongest continuation and maintained your advantage."
            ),
            "excellent": (
                f"Great move! {san} is excellent and keeps you in a strong position. "
                f"You're playing with good accuracy."
            ),
            "good": (
                f"{san} is a solid, reasonable move. It maintains the balance in the position."
            ),
            "book": (
                f"{san} is a well-known opening move. You're following established theory. "
                f"Make sure you understand the ideas behind this move, not just the move itself."
            ),
        }

        base = explanations.get(str(classification), f"{san} - evaluation: {eval_after:.2f}")

        phase = move.phase
        if phase:
            phase_advice = {
                "opening": " In the opening, focus on development and king safety.",
                "middlegame": " In the middlegame, look for tactical opportunities and improve piece placement.",
                "endgame": " In the endgame, precision is key. Calculate carefully and activate your king.",
            }
            base += phase_advice.get(str(phase), "")

        return base

    async def _llm_answer(
        self,
        question: str,
        user: UserProfile,
        game_context: Optional[Dict[str, Any]],
    ) -> str:
        """Use LLM to answer a question."""
        try:
            import openai
            client = openai.AsyncOpenAI(api_key=self.api_key)

            context = ""
            if game_context:
                context = f"\nGame context: {json.dumps(game_context, indent=2)}"

            response = await client.chat.completions.create(
                model="gpt-4",
                messages=[
                    {
                        "role": "system",
                        "content": (
                            "You are Theron, an expert chess coach. Answer questions helpfully "
                            "and concisely. If the question is not chess-related, politely redirect."
                        ),
                    },
                    {
                        "role": "user",
                        "content": f"User {user.display_name or 'Student'} asks: {question}{context}",
                    },
                ],
                max_tokens=300,
                temperature=0.8,
            )
            return response.choices[0].message.content
        except Exception:
            return self._rule_based_answer(question, user, game_context)

    def _rule_based_answer(
        self,
        question: str,
        user: UserProfile,
        game_context: Optional[Dict[str, Any]],
    ) -> str:
        """Rule-based Q&A fallback."""
        q = question.lower()

        if "opening" in q:
            return (
                "Openings are about development and control. Key principles:\n"
                "1. Control the center with pawns\n"
                "2. Develop knights before bishops\n"
                "3. Castle early for king safety\n"
                "4. Don't move the same piece twice in the opening\n"
                "5. Connect your rooks\n\n"
                "I recommend studying the Italian Game or Queen's Gambit as starting points."
            )
        elif "tactic" in q or "puzzle" in q:
            return (
                "Tactics win games! The most important patterns are:\n"
                "• Forks (especially knight forks)\n"
                "• Pins and skewers\n"
                "• Discovered attacks\n"
                "• Deflection and decoy\n"
                "• Back-rank mates\n\n"
                "Practice 10-15 puzzles daily. I've generated some from your games!"
            )
        elif "endgame" in q:
            return (
                "Endgames require precise technique. Master these:\n"
                "• King + Queen vs King (mate in 10)\n"
                "• King + Rook vs King (ladder mate)\n"
                "• King + Pawn vs King (opposition)\n"
                "• Rook endgames (Lucena and Philador positions)\n\n"
                "Study one endgame type per week for best results."
            )
        elif "improve" in q or "better" in q:
            return (
                "To improve at chess:\n"
                "1. Analyze every game you play (win or lose)\n"
                "2. Practice tactics daily\n"
                "3. Study classic games from masters\n"
                "4. Focus on understanding, not memorization\n"
                "5. Play longer time controls (15+ minutes)\n\n"
                "Your personalized study plan has specific recommendations!"
            )
        elif "blunder" in q or "mistake" in q:
            return (
                "Reducing blunders is about habits:\n"
                "• Always check: 'What does my opponent want?'\n"
                "• Look at all checks and captures\n"
                "• Use the 10-second rule for every move\n"
                "• Identify undefended pieces\n\n"
                "Blunder checking is a skill - practice it consciously!"
            )
        else:
            return (
                f"Hello {user.display_name or 'there'}! I'm Theron, your AI chess coach. "
                f"I can help with openings, tactics, endgames, game analysis, and study plans. "
                f"What specific aspect of chess would you like to explore?"
            )

    async def _llm_study_advice(
        self,
        weaknesses: list,
        strengths: list,
        recent_games: list,
        user: UserProfile,
    ) -> str:
        """Use LLM to generate study advice."""
        try:
            import openai
            client = openai.AsyncOpenAI(api_key=self.api_key)

            prompt = (
                f"Player: {user.display_name or 'Student'} (Rating: {user.rating or 'Unrated'})\n"
                f"Weaknesses: {', '.join(weaknesses) or 'None identified'}\n"
                f"Strengths: {', '.join(strengths) or 'None identified'}\n"
                f"Recent games analyzed: {len(recent_games)}\n\n"
                "Provide personalized study advice in 2-3 paragraphs."
            )

            response = await client.chat.completions.create(
                model="gpt-4",
                messages=[
                    {
                        "role": "system",
                        "content": "You are Theron, an encouraging chess coach. Give specific, actionable advice.",
                    },
                    {"role": "user", "content": prompt},
                ],
                max_tokens=300,
                temperature=0.7,
            )
            return response.choices[0].message.content
        except Exception:
            return self._rule_based_study_advice(weaknesses, strengths, recent_games, user)

    def _rule_based_study_advice(
        self,
        weaknesses: list,
        strengths: list,
        recent_games: list,
        user: UserProfile,
    ) -> str:
        """Rule-based study advice."""
        advice_parts = []

        if "tactics" in weaknesses:
            advice_parts.append(
                "Your tactical vision needs work. Spend 30 minutes daily on puzzles, "
                "focusing on calculation sequences of 3+ moves. This is the fastest way to improve."
            )

        if "opening" in weaknesses:
            advice_parts.append(
                "Your opening play is inconsistent. Choose one opening for White and one response "
                "for e4/d4 for Black. Study the main lines and understand the middlegame plans."
            )

        if "endgame" in weaknesses:
            advice_parts.append(
                "Endgame technique will save you many half-points. Focus on king and pawn endgames "
                "first, then rook endgames. These occur most frequently in practice."
            )

        if not advice_parts:
            advice_parts.append(
                "You're doing well! To reach the next level, focus on master game analysis "
                "and deepening your calculation. Study complex positions for 20 minutes daily."
            )

        if strengths:
            advice_parts.append(
                f"Your strengths in {', '.join(strengths)} are excellent assets. "
                f"Leverage these in your games while working on weaknesses."
            )

        return "\n\n".join(advice_parts)

    def _build_move_explanation_prompt(
        self,
        move: MoveData,
        game_context: Dict[str, Any],
        user: UserProfile,
    ) -> str:
        """Build prompt for LLM move explanation."""
        return (
            f"Explain the chess move {move.san} (UCI: {move.uci}) in a position where "
            f"the evaluation is {move.evaluation or 'unknown'}. "
            f"The move is classified as: {move.classification}. "
            f"The best move was: {move.best_move or 'unknown'}. "
            f"Game phase: {move.phase or 'unknown'}. "
            f"Player rating: {user.rating or 'unrated'}. "
            "Keep it under 150 words."
        )
