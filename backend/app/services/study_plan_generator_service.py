from typing import List, Dict, Any, Optional
from datetime import datetime, timedelta
from app.models import StudyPlan, StudyPlanItem, UserProfile


class StudyPlanGeneratorService:
    """Generate personalized study plans based on analysis and player level."""

    STUDY_RESOURCES = {
        "opening": {
            "beginner": [
                {"title": "Opening Principles", "resource": "chess.com/lessons/opening-principles"},
                {"title": "Italian Game", "resource": "lichess.org/study/italian-game"},
            ],
            "intermediate": [
                {"title": "Ruy Lopez Structures", "resource": "lichess.org/study/ruy-lopez"},
                {"title": "Sicilian Defense", "resource": "chess.com/lessons/sicilian"},
            ],
            "advanced": [
                {"title": "Najdorf Variation", "resource": "lichess.org/study/najdorf"},
                {"title": "Opening Repertoire Building", "resource": "chess.com/lessons/repertoire"},
            ],
        },
        "tactics": {
            "beginner": [
                {"title": "Forks and Pins", "resource": "chess.com/puzzles/rating/0-1000"},
                {"title": "Basic Tactics", "resource": "lichess.org/practice/basic-tactics"},
            ],
            "intermediate": [
                {"title": "Intermediate Tactics", "resource": "chess.com/puzzles/rating/1000-1500"},
                {"title": "Deflection and Decoy", "resource": "lichess.org/practice/intermediate-tactics"},
            ],
            "advanced": [
                {"title": "Advanced Combinations", "resource": "chess.com/puzzles/rating/1500-2000"},
                {"title": "Calculation Training", "resource": "lichess.org/practice/calculation"},
            ],
        },
        "endgame": {
            "beginner": [
                {"title": "Basic Checkmates", "resource": "chess.com/lessons/checkmates"},
                {"title": "King and Pawn Endings", "resource": "lichess.org/practice/king-and-pawn"},
            ],
            "intermediate": [
                {"title": "Rook Endgames", "resource": "chess.com/lessons/rook-endgames"},
                {"title": "Minor Piece Endings", "resource": "lichess.org/practice/minor-piece"},
            ],
            "advanced": [
                {"title": "Complex Endgames", "resource": "chess.com/lessons/advanced-endgames"},
                {"title": "Opposition and Triangulation", "resource": "lichess.org/practice/opposition"},
            ],
        },
        "strategy": {
            "beginner": [
                {"title": "Piece Development", "resource": "chess.com/lessons/development"},
                {"title": "Pawn Structures", "resource": "lichess.org/practice/pawn-structures"},
            ],
            "intermediate": [
                {"title": "Positional Play", "resource": "chess.com/lessons/positional-play"},
                {"title": "Prophylaxis", "resource": "lichess.org/practice/prophylaxis"},
            ],
            "advanced": [
                {"title": "Strategic Planning", "resource": "chess.com/lessons/strategic-planning"},
                {"title": "Imbalances", "resource": "lichess.org/practice/imbalances"},
            ],
        },
    }

    def __init__(self):
        pass

    def generate_plan(
        self,
        user: UserProfile,
        weaknesses: List[str],
        strengths: List[str],
        recent_accuracy: float,
        available_hours_per_week: int = 5,
    ) -> StudyPlan:
        """
        Generate a comprehensive study plan tailored to the user.
        """
        level = self._determine_level(recent_accuracy, user.rating)
        focus_areas = self._prioritize_focus_areas(weaknesses, strengths, recent_accuracy)
        time_allocation = self._allocate_time(focus_areas, available_hours_per_week)
        items = self._generate_study_items(focus_areas, time_allocation, level)
        title = self._generate_plan_title(focus_areas, level)
        description = self._generate_plan_description(focus_areas, weaknesses, level)

        return StudyPlan(
            user_id=user.uid,
            title=title,
            description=description,
            items=items,
            focus_areas=focus_areas,
            created_at=datetime.utcnow(),
            updated_at=datetime.utcnow(),
        )

    def _determine_level(self, accuracy: float, rating: Optional[int]) -> str:
        if rating:
            if rating >= 2000 or accuracy >= 90:
                return "advanced"
            elif rating >= 1500 or accuracy >= 75:
                return "intermediate"
            else:
                return "beginner"
        if accuracy >= 90:
            return "advanced"
        elif accuracy >= 75:
            return "intermediate"
        else:
            return "beginner"

    def _prioritize_focus_areas(self, weaknesses: List[str], strengths: List[str], accuracy: float) -> List[str]:
        category_map = {
            "opening": "opening",
            "openings": "opening",
            "tactics": "tactics",
            "tactical": "tactics",
            "calculation": "tactics",
            "endgame": "endgame",
            "endgames": "endgame",
            "positional": "strategy",
            "strategy": "strategy",
            "general_accuracy": "tactics",
        }
        focus_areas = []
        for weakness in weaknesses:
            category = category_map.get(weakness, "tactics")
            if category not in focus_areas:
                focus_areas.append(category)
        if accuracy < 70 and "tactics" not in focus_areas:
            focus_areas.insert(0, "tactics")
        return focus_areas[:3]

    def _allocate_time(self, focus_areas: List[str], total_hours: int) -> Dict[str, int]:
        if not focus_areas:
            return {"tactics": total_hours}
        allocations = {focus_areas[0]: int(total_hours * 0.4)}
        if len(focus_areas) > 1:
            allocations[focus_areas[1]] = int(total_hours * 0.3)
        if len(focus_areas) > 2:
            allocations[focus_areas[2]] = int(total_hours * 0.2)
        allocated = sum(allocations.values())
        allocations["review"] = max(total_hours - allocated, 1)
        return allocations

    def _generate_study_items(self, focus_areas: List[str], time_allocation: Dict[str, int], level: str) -> List[StudyPlanItem]:
        items = []
        item_id = 1
        for area, hours in time_allocation.items():
            if area == "review":
                items.append(StudyPlanItem(
                    id=f"item_{item_id}",
                    title="Review and Consolidation",
                    description="Review previously studied material and play practice games.",
                    category="review",
                    difficulty=self._level_to_difficulty(level),
                    estimated_minutes=hours * 60,
                    resources=["lichess.org", "chess.com/play"],
                ))
                item_id += 1
                continue

            resources = self.STUDY_RESOURCES.get(area, {}).get(level, [])
            if not resources:
                resources = [{"title": f"{area.title()} Fundamentals", "resource": f"chess.com/lessons/{area}"}]

            num_items = min(len(resources), 3)
            minutes_per_item = (hours * 60) // num_items

            for i in range(num_items):
                resource = resources[i] if i < len(resources) else resources[0]
                items.append(StudyPlanItem(
                    id=f"item_{item_id}",
                    title=resource["title"],
                    description=f"Study {resource['title']} to improve your {area} play.",
                    category=area,
                    difficulty=self._level_to_difficulty(level),
                    estimated_minutes=minutes_per_item,
                    resources=[resource["resource"]],
                ))
                item_id += 1
        return items

    def _generate_plan_title(self, focus_areas: List[str], level: str) -> str:
        area_names = {"opening": "Opening", "tactics": "Tactical", "endgame": "Endgame", "strategy": "Strategic"}
        if len(focus_areas) == 1:
            return f"{area_names.get(focus_areas[0], 'Custom')} Mastery Plan"
        elif len(focus_areas) == 2:
            return f"{area_names.get(focus_areas[0], 'Custom')} & {area_names.get(focus_areas[1], 'Advanced')} Development"
        else:
            return "Complete Chess Development Plan"

    def _generate_plan_description(self, focus_areas: List[str], weaknesses: List[str], level: str) -> str:
        descriptions = {
            "beginner": "Build a solid foundation with essential chess fundamentals.",
            "intermediate": "Sharpen your skills and eliminate weaknesses to reach the next level.",
            "advanced": "Refine your technique and master complex positions.",
        }
        base = descriptions.get(level, "Improve your chess with targeted training.")
        if focus_areas:
            areas_text = ", ".join(focus_areas[:-1])
            if len(focus_areas) > 1:
                areas_text += f" and {focus_areas[-1]}"
            else:
                areas_text = focus_areas[0]
            return f"{base} This plan focuses on improving your {areas_text} through structured study and practice."
        return base

    def _level_to_difficulty(self, level: str) -> int:
        return {"beginner": 3, "intermediate": 5, "advanced": 7}.get(level, 5)

    def update_plan_progress(self, plan: StudyPlan, completed_item_id: str) -> StudyPlan:
        for item in plan.items:
            if item.id == completed_item_id:
                item.completed = True
                break
        plan.updated_at = datetime.utcnow()
        return plan
