from fastapi import APIRouter, Depends, HTTPException
from typing import List
from datetime import datetime
from app.models import StudyPlan, StudyPlanItem, UserProfile
from app.dependencies import get_current_user, get_firebase_service
from app.services.firebase_service import FirebaseService

router = APIRouter()


@router.get("/plans", response_model=List[StudyPlan])
async def list_study_plans(
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    return firebase.get_user_study_plans(user.uid)


@router.post("/plans/generate")
async def generate_study_plan(
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    # Get user analysis to build personalized plan
    analyses = firebase.get_user_analyses(user.uid, limit=10)

    # Determine focus areas based on weaknesses
    focus_areas = []
    all_weaknesses = []
    for analysis in analyses:
        all_weaknesses.extend(analysis.get("weaknesses", []))

    if all_weaknesses:
        from collections import Counter
        weakness_counts = Counter(all_weaknesses)
        focus_areas = [w for w, _ in weakness_counts.most_common(3)]
    else:
        focus_areas = ["tactics", "openings", "endgame"]

    items = []
    for i, area in enumerate(focus_areas):
        items.append(
            StudyPlanItem(
                id=f"item_{i}",
                title=f"Improve {area.title()}",
                description=f"Focus on {area} based on your recent games",
                category=area,
                difficulty=3 + i,
                estimated_minutes=15 + (i * 5),
                completed=False,
                resources=[],
            )
        )

    plan = StudyPlan(
        user_id=user.uid,
        title="Personalized Training Plan",
        description=f"Custom plan focusing on: {', '.join(focus_areas)}",
        items=items,
        focus_areas=focus_areas,
    )

    # Store in Firestore
    plan_id = firebase.db.collection("study_plans").add(plan.model_dump(exclude_none=True))[1].id
    plan.id = plan_id

    return plan


@router.get("/plans/{plan_id}", response_model=StudyPlan)
async def get_study_plan(
    plan_id: str,
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    doc = firebase.db.collection("study_plans").document(plan_id).get()
    if not doc.exists:
        raise HTTPException(status_code=404, detail="Study plan not found")
    
    data = doc.to_dict()
    if data.get("user_id") != user.uid:
        raise HTTPException(status_code=403, detail="Not authorized")
    
    data["id"] = doc.id
    return StudyPlan(**data)


@router.put("/plans/{plan_id}/items/{item_id}/complete")
async def complete_study_item(
    plan_id: str,
    item_id: str,
    user: UserProfile = Depends(get_current_user),
    firebase: FirebaseService = Depends(get_firebase_service),
):
    doc_ref = firebase.db.collection("study_plans").document(plan_id)
    doc = doc_ref.get()
    
    if not doc.exists:
        raise HTTPException(status_code=404, detail="Study plan not found")
    
    data = doc.to_dict()
    if data.get("user_id") != user.uid:
        raise HTTPException(status_code=403, detail="Not authorized")
    
    items = data.get("items", [])
    for item in items:
        if item.get("id") == item_id:
            item["completed"] = True
            break
    
    doc_ref.update({"items": items, "updated_at": datetime.utcnow().isoformat()})
    return {"status": "completed", "item_id": item_id}
                
