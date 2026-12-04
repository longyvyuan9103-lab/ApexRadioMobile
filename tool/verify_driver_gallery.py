import concurrent.futures
import json
import re
import urllib.request
from pathlib import Path

source = Path(__file__).resolve().parents[1] / 'lib/data/f1_media_catalog.dart'
text = source.read_text(encoding='utf-8')
entries = re.findall(r"^  '([^']+)': \('([^']+)', '([^']+)'\),", text, re.MULTILINE)

def check(entry):
    driver_id, team, code = entry
    base = f'https://media.formula1.com/image/upload/c_fit,w_1200/q_auto/v1740000001/common/f1/2026/{team}/{code}/2026{team}{code}'
    result = {'driverId': driver_id, 'images': []}
    for side in ('right', 'left'):
        url = base + side + '.webp'
        try:
            request = urllib.request.Request(url, headers={'User-Agent': 'ApexRadio/0.1.0'}, method='HEAD')
            with urllib.request.urlopen(request, timeout=20) as response:
                if response.status == 200 and int(response.headers.get('Content-Length', '1')) > 1000:
                    result['images'].append(url)
        except Exception as error:
            result.setdefault('errors', []).append(f'{side}: {error}')
    print(driver_id, len(result['images']), flush=True)
    return result

with concurrent.futures.ThreadPoolExecutor(max_workers=3) as executor:
    results = list(executor.map(check, entries))
path = Path(__file__).resolve().parents[1] / 'docs/verification/real-data/f1-driver-gallery-urls.json'
path.write_text(json.dumps({'records': results}, ensure_ascii=False, indent=2), encoding='utf-8')
print(path)
