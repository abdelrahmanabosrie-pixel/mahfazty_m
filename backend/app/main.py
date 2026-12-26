import logging
from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from .core import pool, AppError
from .controllers import r

logging.basicConfig(level=logging.INFO)

@asynccontextmanager
async def lifespan(app):
    pool.open(); yield; pool.close()

app = FastAPI(title="Digital Wallet", lifespan=lifespan)
app.add_middleware(CORSMiddleware, allow_origin_regex=r"http://(localhost|127\.0\.0\.1)(:\d+)?",
                   allow_methods=["*"], allow_headers=["*"])

def error(status, code, message):
    return JSONResponse({"error": {"code": code, "message": message}}, status)

@app.exception_handler(AppError)
def app_error(_, e): return error(e.status, e.code, e.message)
@app.exception_handler(RequestValidationError)
def bad_input(_, e): return error(422, "VALIDATION", "Invalid input")

app.include_router(r)
