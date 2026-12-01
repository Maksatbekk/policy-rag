# Backend API image. Build from the repo root:  docker compose build
FROM python:3.14-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    HF_HOME=/app/.hf

WORKDIR /app

# 1) CPU-only PyTorch first. The default Linux wheel pulls ~2 GB of CUDA libraries
#    this app never uses (embeddings run on CPU; the LLM runs elsewhere).
RUN pip install --index-url https://download.pytorch.org/whl/cpu torch==2.14.1

# 2) Everything else (torch is already satisfied, so it is not reinstalled)
COPY backend/requirements.txt backend/requirements.txt
RUN pip install -r backend/requirements.txt

# 3) Code and the source catalog
COPY backend backend
COPY data/raw data/raw

# 4) Build the index inside the image, so the container starts ready to answer.
#    This also downloads the embedding model into the image (no download at runtime).
WORKDIR /app/backend
RUN python -m scripts.extract && python -m scripts.clean \
 && python -m scripts.chunk && python -m scripts.build_index

EXPOSE 8000
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8000/health')"
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
