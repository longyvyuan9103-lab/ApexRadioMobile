import json
import re
import time
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
records_path = ROOT / 'docs/verification/real-data/f1-circuit-records.json'
records = json.loads(records_path.read_text(encoding='utf-8'))['records']
output = []
for record in records:
    url = record['officialUrl']
    item = {'circuitId': record['circuitId'], 'officialUrl': url, 'status': 'missing', 'images': []}
    try:
        request = urllib.request.Request(url, headers={'User-Agent': 'ApexRadio/0.1.0'})
        with urllib.request.urlopen(request, timeout=20) as response:
            html = response.read().decode('utf-8', errors='replace')
        matches = re.findall(r'https://media\.formula1\.com/[^\s"<>\\]+?(?:track)[^\s"<>\\]+?detailed\.(?:webp|png)', html)
        normalized = []
        for match in matches:
            match = match.replace('&amp;', '&')
            if match not in normalized:
                normalized.append(match)
        item['images'] = normalized[:4]
        item['status'] = 'ok' if normalized else 'missing'
    except Exception as error:
        item['status'] = 'error'
        item['error'] = str(error)
    output.append(item)
    print(record['circuitId'], item['status'], len(item['images']), flush=True)
    time.sleep(0.15)
path = ROOT / 'docs/verification/real-data/f1-circuit-images.json'
path.write_text(json.dumps({'records': output}, ensure_ascii=False, indent=2), encoding='utf-8')
print(path)
