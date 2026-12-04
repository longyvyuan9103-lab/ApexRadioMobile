from pathlib import Path
from bs4 import BeautifulSoup
import json

root = Path(__file__).resolve().parents[1]
path = root / "docs/verification/real-data/f1-article-sample.html"
soup = BeautifulSoup(path.read_text(encoding="utf-8"), "html.parser")

for tag in soup.find_all("meta"):
    key = tag.get("property") or tag.get("name") or tag.get("itemprop")
    if key and any(word in key.lower() for word in ("date", "time", "title", "image", "publisher", "author")):
        print("META", key, tag.get("content"))

for script in soup.find_all("script", attrs={"type": "application/ld+json"}):
    text = script.string or script.get_text()
    print("JSONLD", text[:5000])

paragraphs = []
for p in soup.find_all("p"):
    text = p.get_text(" ", strip=True)
    if len(text) > 40:
        paragraphs.append((p.get("class"), text[:300]))
print("PARAGRAPH_COUNT", len(paragraphs))
for item in paragraphs[:20]:
    print("P", item)
