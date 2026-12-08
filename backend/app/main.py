
from contextlib import asynccontextmanager

from fastapi import FastAPI

from app.database import engine, Base
from app import models
from app.routes import auth, devices, events, commands


@asynccontextmanager
async def lifespan(app: FastAPI):
    Base.metadata.create_all(bind=engine)
    yield


app = FastAPI(
    title="SENTINEL API",
    description="Laptop and Mobile Security Platform",
    version="1.0.0",
    lifespan=lifespan
)


app.include_router(auth.router)
app.include_router(devices.router)
app.include_router(events.router)
app.include_router(commands.router)


@app.get("/")
def home():
    return {
        "application": "SENTINEL",
        "status": "running"
    }


@app.get("/health")
def health():
    return {"server": "online"}
