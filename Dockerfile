FROM python:3.12-slim

ARG VERSION=dev
LABEL org.opencontainers.image.version="${VERSION}"
LABEL org.opencontainers.image.title="hdhomerun-epg-local"
LABEL org.opencontainers.image.description="Local build of HDHomeRun EPG to XMLTV"

WORKDIR /code

COPY requirements.txt .

RUN pip install --no-cache-dir -r requirements.txt

# Create a non-root user
RUN addgroup --gid 1001 appuser && \
    adduser --uid 1001 --gid 1001 --disabled-password --gecos "" appuser

# Copy the library and application
COPY --chown=appuser:appuser hdhomerun_epg/ /code/hdhomerun_epg/
COPY --chown=appuser:appuser app/ /code/app/

# Pre-create the cache directory so it's writable by the non-root user
# even before a host volume is mounted on top of it.
RUN mkdir -p /code/cache && chown appuser:appuser /code/cache

# Expose port
EXPOSE 8000

# Switch to non-root user
USER 1001

# Run the application
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
