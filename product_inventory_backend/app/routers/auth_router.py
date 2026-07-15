from fastapi import APIRouter
from fastapi import Depends

from app.auth import get_current_user


router = APIRouter(
    prefix="/api/v1/auth",
    tags=["Autenticación"],
)


@router.get("/me")
def get_authenticated_user(
    current_user: dict = Depends(
        get_current_user
    ),
):
    return {
        "uid": current_user["uid"],
        "email": current_user["email"],
        "emailVerified": current_user[
            "emailVerified"
        ],
        "authenticated": True,
    }