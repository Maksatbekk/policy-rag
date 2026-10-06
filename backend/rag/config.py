from pathlib import Path
import os
from dotenv import load_dotenv

# Folder locations, worked out from where THIS file lives
BACKEND_DIR = Path(__file__).resolve().parents[1]   # .../policy-rag/backend
REPO_ROOT = BACKEND_DIR.parent                      # .../policy-rag

# Load secrets from backend/.env
load_dotenv(BACKEND_DIR / ".env")

# Data folders
RAW_DIR = REPO_ROOT / "data" / "raw"
PROCESSED_DIR = REPO_ROOT / "data" / "processed"

# Secrets (crash immediately with a clear error if missing)
ANTHROPIC_API_KEY = os.environ["ANTHROPIC_API_KEY"]

# Models
EMBEDDING_MODEL = "all-MiniLM-L6-v2"
LLM_MODEL = "claude-haiku-4-5-20251001"
