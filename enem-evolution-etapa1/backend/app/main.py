from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

app = FastAPI(
    title="ENEM Evolution API",
    version="0.1.0",
    description="API da plataforma educacional ENEM Evolution. Não é um serviço oficial do Inep ou do governo."
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:3000"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.get("/", tags=["system"])
def root():
    return {"name": "ENEM Evolution API", "version": "0.1.0", "status": "ok"}

@app.get("/health", tags=["system"])
def health():
    return {"status": "healthy"}
