"""Weather for the app (weather screen, flight-delay predictor), from free providers with no API key.

1. Open-Meteo (best data: visibility, gusts, snowfall).
2. MET Norway Locationforecast (api.met.no) when Open-Meteo fails, e.g. 429 Too Many Requests: Render's
   shared outbound IP regularly uses up Open-Meteo's free daily quota.

Both are turned into one normalised shape (WMO weather codes, km/h, Asia/Karachi local times).
Coordinates are rounded to 2 decimals and good results are cached for 60 minutes, so the upstreams see very few
calls; when every provider fails, the last good result (up to 24 h old) is served and marked stale.
"""
import logging
import time
from collections import defaultdict
from datetime import datetime, timedelta, timezone

import httpx

from .config import settings

log = logging.getLogger(__name__)

PKT = timezone(timedelta(hours=5))
FRESH_SECONDS = 60 * 60
STALE_SECONDS = 24 * 60 * 60
OPEN_METEO_COOLDOWN = 10 * 60  # after a 429, go straight to MET Norway for a while
MET_NO_UA = "SkarduTravel/1.3 github.com/Muhammad-Alam12/skardutravel_-111"

OPEN_METEO_URL = "https://api.open-meteo.com/v1/forecast"
MET_NO_URL = "https://api.met.no/weatherapi/locationforecast/2.0/compact"

_cache: dict[tuple[float, float], tuple[float, dict]] = {}
_open_meteo_blocked_until = 0.0


class WeatherUnavailable(Exception):
    """No provider answered and there is no recent copy."""


def _get_json(url: str, params: dict, headers: dict) -> dict:
    r = httpx.get(url, params=params, headers=headers, timeout=12)
    r.raise_for_status()
    return r.json()


def reset_cache():
    global _open_meteo_blocked_until
    _cache.clear()
    _open_meteo_blocked_until = 0.0


# ------------------------------------------------ Open-Meteo
def _from_open_meteo(lat: float, lng: float) -> dict:
    d = _get_json(OPEN_METEO_URL, {
        "latitude": lat, "longitude": lng, "timezone": "Asia/Karachi", "forecast_days": 7,
        "current": "temperature_2m,wind_speed_10m,wind_gusts_10m,cloud_cover,visibility,weather_code",
        "hourly": "cloud_cover,visibility,wind_gusts_10m,weather_code",
        "daily": "weather_code,temperature_2m_max,temperature_2m_min,snowfall_sum,precipitation_sum",
    }, {"User-Agent": settings.USER_AGENT})
    cur, h, dy = d.get("current") or {}, d.get("hourly") or {}, d.get("daily") or {}

    def at(series: dict, key: str, i: int):
        v = series.get(key) or []
        return v[i] if i < len(v) else None

    return {
        "source": "open-meteo",
        "current": {"temperature_c": cur.get("temperature_2m"), "wind_kmh": cur.get("wind_speed_10m"),
                    "gusts_kmh": cur.get("wind_gusts_10m"), "cloud_cover": cur.get("cloud_cover"),
                    "visibility_m": cur.get("visibility"), "weather_code": cur.get("weather_code")},
        "hourly": [{"time": t, "cloud_cover": at(h, "cloud_cover", i), "visibility_m": at(h, "visibility", i),
                    "gusts_kmh": at(h, "wind_gusts_10m", i), "weather_code": at(h, "weather_code", i)}
                   for i, t in enumerate(h.get("time") or [])],
        "daily": [{"date": t, "max_c": at(dy, "temperature_2m_max", i), "min_c": at(dy, "temperature_2m_min", i),
                   "snow_cm": at(dy, "snowfall_sum", i) or 0, "precip_mm": at(dy, "precipitation_sum", i) or 0,
                   "weather_code": at(dy, "weather_code", i)}
                  for i, t in enumerate(dy.get("time") or [])],
    }


# ------------------------------------------------ MET Norway
def symbol_to_wmo(symbol: str | None) -> int:
    """MET Norway symbol_code ("lightsnowshowers_day") -> the closest WMO weather code."""
    s = (symbol or "").split("_")[0]
    if not s:
        return 0
    if "thunder" in s:
        return 95
    if s == "fog":
        return 45
    light, heavy, showers = s.startswith("light"), s.startswith("heavy"), "showers" in s
    if "sleet" in s:
        return 66 if light else 67
    if "snow" in s:
        if showers:
            return 86 if heavy else 85
        return 71 if light else 75 if heavy else 73
    if "rain" in s:
        if showers:
            return 82 if heavy else 80 if light else 81
        return 61 if light else 65 if heavy else 63
    return {"clearsky": 0, "fair": 1, "partlycloudy": 2, "cloudy": 3}.get(s, 3)


def estimate_visibility_m(cloud: float | None, symbol: str | None) -> int:
    """MET Norway's compact forecast has no visibility: estimate it from fog symbols, precipitation and cloud."""
    s = symbol or ""
    cloud = cloud or 0
    if "fog" in s:
        return 800
    if "heavy" in s and ("snow" in s or "rain" in s or "sleet" in s):
        return 2000
    if "snow" in s or "sleet" in s:
        return 4000
    if "rain" in s:
        return 7000
    if cloud >= 90:
        return 9000
    return 20000


def _from_met_no(lat: float, lng: float) -> dict:
    d = _get_json(MET_NO_URL, {"lat": lat, "lon": lng}, {"User-Agent": MET_NO_UA})
    series = ((d.get("properties") or {}).get("timeseries")) or []
    hourly, days = [], defaultdict(lambda: {"temps": [], "precip": 0.0, "snow": 0.0, "codes": []})
    for e in series:
        try:
            t = datetime.fromisoformat(e["time"].replace("Z", "+00:00")).astimezone(PKT)
        except (KeyError, ValueError):
            continue
        data = e.get("data") or {}
        inst = (data.get("instant") or {}).get("details") or {}
        nxt = data.get("next_1_hours") or data.get("next_6_hours") or data.get("next_12_hours") or {}
        symbol = (nxt.get("summary") or {}).get("symbol_code")
        precip = (nxt.get("details") or {}).get("precipitation_amount") or 0
        cloud = inst.get("cloud_area_fraction")
        wind = inst.get("wind_speed")
        wind_kmh = round(wind * 3.6, 1) if wind is not None else None
        code = symbol_to_wmo(symbol)
        row = {"time": t.strftime("%Y-%m-%dT%H:00"), "cloud_cover": cloud,
               "visibility_m": estimate_visibility_m(cloud, symbol),
               "gusts_kmh": round(wind_kmh * 1.5, 1) if wind_kmh is not None else None,  # compact has no gusts
               "weather_code": code, "temperature_c": inst.get("air_temperature"), "wind_kmh": wind_kmh}
        hourly.append(row)
        day = days[t.date().isoformat()]
        if inst.get("air_temperature") is not None:
            day["temps"].append(inst["air_temperature"])
        # count each period once: hourly entries carry next_1_hours, the far ones only next_6_hours
        day["precip"] += precip
        if symbol and ("snow" in symbol or "sleet" in symbol):
            day["snow"] += precip  # about 1 cm of snow per mm of water
        day["codes"].append(code)
    if not hourly:
        raise ValueError("MET Norway returned no timeseries")
    first = hourly[0]
    return {
        "source": "met.no",
        "current": {"temperature_c": first["temperature_c"], "wind_kmh": first["wind_kmh"],
                    "gusts_kmh": first["gusts_kmh"], "cloud_cover": first["cloud_cover"],
                    "visibility_m": first["visibility_m"], "weather_code": first["weather_code"]},
        "hourly": hourly,
        "daily": [{"date": k, "max_c": max(v["temps"]) if v["temps"] else None,
                   "min_c": min(v["temps"]) if v["temps"] else None, "snow_cm": round(v["snow"], 1),
                   "precip_mm": round(v["precip"], 1), "weather_code": max(v["codes"]) if v["codes"] else 0}
                  for k, v in sorted(days.items())][:7],
    }


# ------------------------------------------------ public entry point
def get_forecast(lat: float, lng: float) -> tuple[dict, bool]:
    """Returns (forecast, stale). Raises WeatherUnavailable when nothing (not even a 24 h old copy) is there."""
    global _open_meteo_blocked_until
    key = (round(lat, 2), round(lng, 2))
    now = time.time()
    hit = _cache.get(key)
    if hit and now - hit[0] < FRESH_SECONDS:
        return hit[1], False
    providers = []
    if now >= _open_meteo_blocked_until:
        providers.append(("open-meteo", _from_open_meteo))
    providers.append(("met.no", _from_met_no))
    for name, fetch in providers:
        try:
            data = fetch(*key)
        except Exception as e:  # noqa: BLE001 - any provider failure means: try the next one
            if name == "open-meteo" and isinstance(e, httpx.HTTPStatusError) and e.response.status_code == 429:
                _open_meteo_blocked_until = now + OPEN_METEO_COOLDOWN
            log.warning("weather provider %s failed for %s: %s", name, key, e)
            continue
        if len(_cache) > 500:
            _cache.clear()
        _cache[key] = (now, data)
        return data, False
    if hit and now - hit[0] < STALE_SECONDS:
        return hit[1], True
    raise WeatherUnavailable("Weather is unavailable right now. Please try again in a little while.")
