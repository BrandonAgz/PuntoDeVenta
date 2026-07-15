from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.database import close_database
from app.database import initialize_database
from app.firebase_config import initialize_firebase
from app.routers.auth_router import router as auth_router
from app.routers.products_router import (
    router as products_router,
)


@asynccontextmanager
async def lifespan(app: FastAPI):
    initialize_firebase()
    initialize_database()

    print(
        "Firebase inicializado correctamente"
    )
    print(
        "MongoDB conectado correctamente"
    )

    yield

    close_database()


app = FastAPI(
    title="API de administración de productos",
    description=(
        "Backend para autenticación mediante "
        "Firebase y CRUD de productos con MongoDB."
    ),
    version="1.0.0",
    lifespan=lifespan,
)


app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get(
    "/health",
    tags=["Sistema"],
)
def health():
    return {
        "status": "ok",
        "service": "products-api",
    }


app.include_router(auth_router)
app.include_router(products_router)