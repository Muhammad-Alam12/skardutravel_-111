"""Weather fallbacks: Open-Meteo 429 -> MET Norway; both down -> a friendly available:false (never a 5xx)."""
import httpx

from app import weather_service


class _Resp:
    def __init__(self, url, status, body=None):
        self.status_code, self._body = status, body
        self._req = httpx.Request("GET", url)

    def raise_for_status(self):
        if self.status_code >= 400:
            raise httpx.HTTPStatusError(f"{self.status_code} error", request=self._req,
                                        response=httpx.Response(self.status_code, request=self._req))

    def json(self):
        return self._body


def _met_no_body():
    def entry(t, temp, symbol, precip, cloud=95.0):
        return {"time": t, "data": {
            "instant": {"details": {"air_temperature": temp, "wind_speed": 5.0, "cloud_area_fraction": cloud}},
            "next_1_hours": {"summary": {"symbol_code": symbol}, "details": {"precipitation_amount": precip}}}}
    return {"properties": {"timeseries": [
        entry("2030-01-01T02:00:00Z", -4.0, "heavysnow", 3.0),  # 07:00 PKT
        entry("2030-01-01T03:00:00Z", -2.0, "snow", 2.5),
        entry("2030-01-01T09:00:00Z", 1.0, "fog", 0.0),
        entry("2030-01-02T06:00:00Z", 3.0, "clearsky_day", 0.0, cloud=0.0),
    ]}}


def _fake_get(calls, open_meteo_status=429, met_no_status=200):
    def fake(url, params=None, headers=None, timeout=None):
        calls.append((url, dict(params or {}), dict(headers or {})))
        if "open-meteo" in url:
            return _Resp(url, open_meteo_status, {})
        if "met.no" in url:
            return _Resp(url, met_no_status, _met_no_body() if met_no_status == 200 else None)
        raise AssertionError(url)
    return fake


def test_open_meteo_429_falls_back_to_met_no(client, monkeypatch):
    weather_service.reset_cache()
    calls = []
    monkeypatch.setattr(weather_service.httpx, "get", _fake_get(calls))
    r = client.get("/api/weather", params={"lat": 35.2971, "lng": 75.6333})
    assert r.status_code == 200
    w = r.json()
    assert w["available"] is True and w["source"] == "met.no" and w["stale"] is False
    assert w["current"]["temperature_c"] == -4.0 and w["current"]["description"] == "Heavy snow"
    assert w["current"]["wind_kmh"] == 18.0  # 5 m/s
    day1 = w["daily"][0]
    assert day1["max_c"] == 1.0 and day1["min_c"] == -4.0 and day1["snow_cm"] == 5.5 and day1["precip_mm"] == 5.5
    assert any("snow" in a.lower() for a in w["alerts"])
    met = [c for c in calls if "met.no" in c[0]]
    assert met[0][1] == {"lat": 35.3, "lon": 75.63}  # rounded to 2 decimals
    assert "SkarduTravel" in met[0][2]["User-Agent"]

    # cached: no more upstream calls within the hour
    n = len(calls)
    assert client.get("/api/weather", params={"lat": 35.2979, "lng": 75.6329}).json()["available"] is True
    assert len(calls) == n

    # flights use the same fallback; fog / snow symbols give a low estimated visibility
    weather_service.reset_cache()
    f = client.get("/api/flights/conditions").json()
    assert all(not a.get("unavailable") for a in f["airports"])
    kdu = next(a for a in f["airports"] if a["code"] == "KDU")
    assert kdu["source"] == "met.no" and kdu["now"]["visibility_km"] < 5 and kdu["now"]["risk"] == "high"


def test_all_providers_down_returns_friendly_200(client, monkeypatch):
    weather_service.reset_cache()
    monkeypatch.setattr(weather_service.httpx, "get", _fake_get([], open_meteo_status=429, met_no_status=503))
    r = client.get("/api/weather", params={"lat": 10.0, "lng": 10.0})
    assert r.status_code == 200
    assert r.json()["available"] is False and "unavailable" in r.json()["message"].lower()
    f = client.get("/api/flights/conditions")
    assert f.status_code == 200 and all(a.get("unavailable") for a in f.json()["airports"])


def test_stale_copy_is_served_when_everything_fails(client, monkeypatch):
    weather_service.reset_cache()
    monkeypatch.setattr(weather_service.httpx, "get", _fake_get([]))
    assert client.get("/api/weather", params={"lat": 20.0, "lng": 20.0}).json()["available"] is True
    # an hour and a bit later, both providers are down
    key = (20.0, 20.0)
    ts, data = weather_service._cache[key]
    weather_service._cache[key] = (ts - 2 * 3600, data)
    monkeypatch.setattr(weather_service.httpx, "get", _fake_get([], open_meteo_status=500, met_no_status=500))
    w = client.get("/api/weather", params={"lat": 20.0, "lng": 20.0}).json()
    assert w["available"] is True and w["stale"] is True


def test_symbol_mapping():
    assert weather_service.symbol_to_wmo("clearsky_night") == 0
    assert weather_service.symbol_to_wmo("lightsnowshowers_day") == 85
    assert weather_service.symbol_to_wmo("heavyrainandthunder") == 95
    assert weather_service.symbol_to_wmo("fog") == 45
    assert weather_service.estimate_visibility_m(10, "fog") < 1000
    assert weather_service.estimate_visibility_m(10, "clearsky_day") >= 10000
