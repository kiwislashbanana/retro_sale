from __future__ import annotations

import json
from datetime import datetime, timedelta, timezone
from typing import Any
from urllib.parse import urlencode
from urllib.request import Request, urlopen


SUPPORTED_CURRENCIES = ("USD", "EUR", "KZT", "RUB", "JPY", "GBP")
_CACHE: dict[str, Any] = {"expires_at": datetime.min.replace(tzinfo=timezone.utc), "payload": None}


def latest_exchange_rates(base: str = "USD") -> dict[str, Any]:
    normalized_base = base.strip().upper()
    if normalized_base not in SUPPORTED_CURRENCIES:
        normalized_base = "USD"

    now = datetime.now(timezone.utc)
    if _CACHE["payload"] and _CACHE["payload"].get("base") == normalized_base and now < _CACHE["expires_at"]:
        return _CACHE["payload"]

    quotes = ",".join(currency for currency in SUPPORTED_CURRENCIES if currency != normalized_base)
    params = urlencode({"base": normalized_base, "quotes": quotes})
    request = Request(
        f"https://api.frankfurter.dev/v2/rates?{params}",
        headers={
            "Accept": "application/json",
            "User-Agent": "RetroFinder/1.0 (+https://github.com/kiwislashbanana/retro_sale)",
        },
        method="GET",
    )
    with urlopen(request, timeout=15) as response:
        data = json.loads(response.read().decode("utf-8"))

    if isinstance(data, list):
        rates = {
            str(row.get("quote")).upper(): float(row.get("rate"))
            for row in data
            if isinstance(row, dict) and row.get("quote") and row.get("rate") is not None
        }
        rate_date = data[0].get("date") if data and isinstance(data[0], dict) else None
    else:
        rates = {currency: float(value) for currency, value in (data.get("rates") or {}).items()}
        rate_date = data.get("date")
    rates[normalized_base] = 1.0
    payload = {
        "base": normalized_base,
        "date": rate_date,
        "rates": rates,
        "provider": "Frankfurter",
        "updated_at": now.isoformat(),
    }
    _CACHE["payload"] = payload
    _CACHE["expires_at"] = now + timedelta(hours=1)
    return payload
