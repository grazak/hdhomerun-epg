#!/bin/bash
# deploy.sh — rebuild the image and recreate the hdhomerunepgxml container
# from scratch, with every setting baked in. Run this from the same folder
# as the Dockerfile (the one containing app/ and hdhomerun_epg/).
#
# Usage:
#   chmod +x deploy.sh
#   ./deploy.sh
#
# Edit the variables below to change a setting permanently. After editing,
# just re-run this script — it removes and recreates the container.

set -euo pipefail

# ---- Container settings -----------------------------------------------
CONTAINER_NAME="hdhomerunepgxml"
IMAGE_NAME="hdhomerun-epg-local"
VERSION="1.0.0"   # <- bump this each time you make a meaningful change
HOST_PORT="8080"
CONTAINER_PORT="8000"
HOST_DATA_DIR="/mnt/user/epgdata/"
CONTAINER_DATA_DIR="/data"

# ---- App settings (HDHOMERUN_* environment variables) ------------------
HDHOMERUN_HOST="192.168.1.63"
HDHOMERUN_EPG_DAYS="7"
HDHOMERUN_EPG_HOURS="4"
HDHOMERUN_OUTPUT_FILENAME="epg.xml"
HDHOMERUN_DEBUG_MODE="on"
HDHOMERUN_CACHE_DB_PATH="/data/epg_cache.db"
HDHOMERUN_CACHE_TTL_SECONDS="86400"
HDHOMERUN_CACHE_ENABLED="true"
# -------------------------------------------------------------------------

IMAGE_TAG="${IMAGE_NAME}:${VERSION}"

echo "==> Building image '${IMAGE_TAG}' from $(pwd)"
docker build --build-arg VERSION="${VERSION}" -t "${IMAGE_TAG}" -t "${IMAGE_NAME}:latest" .

echo "==> Removing any existing container named '${CONTAINER_NAME}' (if present)"
docker rm -f "${CONTAINER_NAME}" 2>/dev/null || true

echo "==> Starting '${CONTAINER_NAME}' from '${IMAGE_TAG}'"
docker run -d \
  --name="${CONTAINER_NAME}" \
  --net='bridge' \
  --restart unless-stopped \
  -p "${HOST_PORT}:${CONTAINER_PORT}/tcp" \
  -v "${HOST_DATA_DIR}:${CONTAINER_DATA_DIR}:rw" \
  -e HDHOMERUN_HOST="${HDHOMERUN_HOST}" \
  -e HDHOMERUN_EPG_DAYS="${HDHOMERUN_EPG_DAYS}" \
  -e HDHOMERUN_EPG_HOURS="${HDHOMERUN_EPG_HOURS}" \
  -e HDHOMERUN_OUTPUT_FILENAME="${HDHOMERUN_OUTPUT_FILENAME}" \
  -e HDHOMERUN_DEBUG_MODE="${HDHOMERUN_DEBUG_MODE}" \
  -e HDHOMERUN_CACHE_DB_PATH="${HDHOMERUN_CACHE_DB_PATH}" \
  -e HDHOMERUN_CACHE_TTL_SECONDS="${HDHOMERUN_CACHE_TTL_SECONDS}" \
  -e HDHOMERUN_CACHE_ENABLED="${HDHOMERUN_CACHE_ENABLED}" \
  "${IMAGE_TAG}"

echo "==> Done. Tailing startup log (Ctrl+C to stop watching, container keeps running):"
sleep 1
docker logs -f "${CONTAINER_NAME}"
