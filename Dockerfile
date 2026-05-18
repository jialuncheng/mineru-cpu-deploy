# MinerU 3.1.6 — CPU-only deployment image
# Target: Linux x86_64 (Ubuntu 24.04, GCP n1-standard-4), no GPU.
# Serves the `mineru-api` FastAPI service for PDF -> Markdown parsing.

# --- Base image ------------------------------------------------------------
# Slim Python 3.12 keeps the image small; MinerU 3.1.6 supports Python 3.12.
FROM python:3.12-slim

# --- System packages -------------------------------------------------------
# libgl1 / libglib2.0-0 : required by OpenCV (image preprocessing in pipeline)
# libgomp1              : OpenMP runtime used by ONNX / numpy / torch CPU ops
# fonts-noto-core/cjk   : correct rendering of Latin + CJK glyphs during layout
# tini                  : minimal init (reaps zombies, forwards signals)
# curl                  : used by the container HEALTHCHECK
RUN apt-get update && apt-get install -y --no-install-recommends \
        libgl1 \
        libglib2.0-0 \
        libgomp1 \
        fonts-noto-core \
        fonts-noto-cjk \
        tini \
        curl \
    && rm -rf /var/lib/apt/lists/*

# --- Python dependencies ---------------------------------------------------
# Pin MinerU exactly to 3.1.6 to match the Mac dev environment.
# The [core] extra pulls the pipeline backend dependencies (CPU mode).
RUN pip install --no-cache-dir "mineru[core]==3.1.6"

# --- Runtime environment ---------------------------------------------------
# HF_HOME                              : where model weights are cached (volume)
# MINERU_DEVICE_MODE=cpu               : force CPU; never attempt CUDA
# MINERU_API_MAX_CONCURRENT_REQUESTS=3 : cap parallel parse jobs (memory bound)
# MINERU_API_ENABLE_FASTAPI_DOCS=1     : expose /docs (also used by healthcheck)
ENV HF_HOME=/data/huggingface \
    MINERU_DEVICE_MODE=cpu \
    MINERU_API_MAX_CONCURRENT_REQUESTS=3 \
    MINERU_API_ENABLE_FASTAPI_DOCS=1

# --- Working directory & network ------------------------------------------
# /data holds the HF cache and parse output (both mounted as volumes).
WORKDIR /data
EXPOSE 8000

# --- Entrypoint ------------------------------------------------------------
# tini as PID 1 for proper signal handling and zombie reaping.
ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["mineru-api", "--host", "0.0.0.0", "--port", "8000"]
