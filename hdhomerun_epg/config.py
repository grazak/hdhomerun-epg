import logging
import os

from pydantic_settings import BaseSettings

logger = logging.getLogger(__name__)


class Settings(BaseSettings):
    host: str = "hdhomerun.local"
    epg_days: int = 4
    epg_hours: int = 2
    # NOTE: not currently read anywhere in app/main.py. The live /epg.xml
    # endpoint builds XML in memory (XMLTVGenerator().generate(...)) and
    # returns it directly over HTTP - it never calls write_to_file() or
    # references this setting. Kept here because the underlying
    # XMLTVGenerator class supports writing to a file on disk, in case a
    # future script or cron job wants that mode instead of the HTTP endpoint.
    # Setting this env var today has no visible effect.
    output_filename: str = "epg.xml"
    debug_mode: str = "on"
    cache_db_path: str = "epg_cache.db"
    cache_ttl_seconds: int = 86400  # 24 Hours
    cache_enabled: bool = True

    class Config:
        env_prefix = "HDHOMERUN_"
        # If you mount a .env file into the container at /code/.env, it will
        # be loaded automatically. This has NO effect on a .env file that
        # only sits next to your docker-compose.yml on the host - that file
        # is read by Docker Compose itself, not by this app. To set values
        # from Compose, they must appear under the "environment:" block.
        env_file = "/code/.env"
        env_file_encoding = "utf-8"


settings = Settings()


def log_loaded_settings() -> None:
    """Print every setting actually in effect, and where pydantic-settings
    sourced it from, so it's obvious at a glance in the container logs
    whether your environment variables were picked up.

    Source is determined by checking os.environ directly for the matching
    HDHOMERUN_<FIELD> name, rather than comparing the loaded value to the
    field's default - a value that happens to match the default (e.g.
    explicitly setting HDHOMERUN_CACHE_ENABLED=true when the default is
    already True) would otherwise be misreported as "default" even though
    an environment variable was genuinely set.
    """
    logger.info("⚙️  Loaded configuration (env_prefix='HDHOMERUN_'):")
    for field_name in settings.model_fields:
        value = getattr(settings, field_name)
        env_var_name = f"HDHOMERUN_{field_name.upper()}"
        source = "ENV/override" if env_var_name in os.environ else "default"
        logger.info(f"   {env_var_name} = {value!r}  ({source})")
