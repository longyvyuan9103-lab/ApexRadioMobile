"""Audit current-season official F1 circuit facts and race lap records.

This script only refreshes verification JSON. It never rewrites Dart catalog
values, so an official-source mismatch must be reviewed explicitly.
"""
from pathlib import Path
from bs4 import BeautifulSoup
from datetime import datetime, timezone
import json
import re
import time
import urllib.request

root = Path(__file__).resolve().parents[1]
catalog = (root / "lib/data/circuit_catalog.dart").read_text(encoding="utf-8")
entries = re.findall(
    r"'([^']+)': CircuitFacts\(\s*circuitId: '[^']+',\s*"
    r"lengthKm: ([0-9.]+),\s*laps: (\d+),\s*"
    r"raceDistanceKm: ([0-9.]+),\s*officialUrl: '([^']+)'",
    catalog,
    flags=re.DOTALL,
)
records = []
facts = []
for circuit_id, length, laps, distance, url in entries:
    request = urllib.request.Request(url, headers={"User-Agent": "ApexRadio/0.1.0"})
    try:
        with urllib.request.urlopen(request, timeout=25) as response:
            source = response.read().decode("utf-8")
        text = BeautifulSoup(source, "html.parser").get_text(" ", strip=True)
        match = re.search(
            r"Fastest lap time\s*([0-9]+:[0-9]{2}\.[0-9]{3})\s*"
            r"([^()]+?)\s*\((\d{4})\)",
            text,
        )
        item = {
            "circuitId": circuit_id,
            "officialUrl": url,
            "status": "ok" if match else "not_found",
        }
        if match:
            item.update(
                lapTime=match.group(1),
                driver=match.group(2).strip(),
                year=int(match.group(3)),
            )
        records.append(item)

        length_match = re.search(r"Circuit length\s*([0-9.]+)\s*km", text, re.I)
        laps_match = re.search(r"Number of laps\s*(\d+)", text, re.I)
        distance_match = re.search(r"Race distance\s*([0-9.]+)\s*km", text, re.I)
        official = {
            "lengthKm": float(length_match.group(1)) if length_match else None,
            "laps": int(laps_match.group(1)) if laps_match else None,
            "raceDistanceKm": float(distance_match.group(1)) if distance_match else None,
        }
        local = {
            "lengthKm": float(length),
            "laps": int(laps),
            "raceDistanceKm": float(distance),
        }
        fact_item = {
            "circuitId": circuit_id,
            "officialUrl": url,
            "local": local,
            "official": official,
            "status": "match" if local == official else "mismatch",
        }
        facts.append(fact_item)
        print(circuit_id, fact_item["status"], official, item.get("lapTime"))
    except Exception as error:
        message = str(error)
        records.append({"circuitId": circuit_id, "officialUrl": url, "status": message})
        facts.append({"circuitId": circuit_id, "officialUrl": url, "status": message})
        print(circuit_id, "ERROR", error)
    time.sleep(0.2)

fetched_at = datetime.now(timezone.utc).isoformat()
output = {
    "fetchedAt": fetched_at,
    "note": "Formula 1 labels this field Fastest lap time; it is treated as an official race lap record, not an all-time qualifying record.",
    "records": records,
}
path = root / "docs/verification/real-data/f1-circuit-records.json"
path.write_text(json.dumps(output, ensure_ascii=False, indent=2), encoding="utf-8")
print("SAVED", path)

facts_output = {
    "fetchedAt": fetched_at,
    "note": "Official Circuit length, Number of laps and Race distance fields are compared verbatim with the local Dart catalog. Race distance is never calculated as length multiplied by laps.",
    "facts": facts,
}
facts_path = root / "docs/verification/real-data/f1-circuit-facts-audit.json"
facts_path.write_text(
    json.dumps(facts_output, ensure_ascii=False, indent=2), encoding="utf-8"
)
print("SAVED", facts_path)
