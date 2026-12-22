from functools import lru_cache
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    APP_NAME: str = "Skardu Travel API"
    SECRET_KEY: str = "change-me-to-a-long-random-string"
    ACCESS_TOKEN_MINUTES: int = 60 * 24 * 7
    DATABASE_URL: str = "sqlite:///./gbtravel.db"
    UPLOAD_DIR: str = "./uploads"
    UPLOAD_STORAGE: str = "disk"  # "disk" or "db" (free hosts with no persistent disk)
    COMMISSION_PERCENT: float = 10.0
    OVERPASS_URL: str = "https://overpass-api.de/api/interpreter"
    OSRM_URL: str = "https://router.project-osrm.org"
    NOMINATIM_URL: str = "https://nominatim.openstreetmap.org"
    USER_AGENT: str = "SkarduTravelApp/1.0 (contact@example.com)"
    ADMIN_EMAIL: str = "admin@example.com"
    ADMIN_PASSWORD: str = "admin12345"
    SEED_DEMO: bool = True  # demo hotels/cars/tours/users (password demo1234) for testing
    # A demo admin login (admin@demo.skardutravel.pk / admin1234) for trying the admin app on the demo server.
    # Set DEMO_ADMIN=false before real launch.
    DEMO_ADMIN: bool = True
    CORS_ORIGINS: str = "*"


@lru_cache
def get_settings() -> Settings:
    return Settings()


settings = get_settings()
