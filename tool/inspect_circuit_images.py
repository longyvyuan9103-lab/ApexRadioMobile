from pathlib import Path
from bs4 import BeautifulSoup
import re

root = Path(__file__).resolve().parents[1]
path = root / "docs/verification/real-data/f1-qatar-page.html"
soup = BeautifulSoup(path.read_text(encoding="utf-8"), "html.parser")
seen = set()
for image in soup.find_all("img"):
    values = [image.get("src", ""), image.get("alt", "")]
    for source_set in image.get("srcset", "").split(","):
        values.append(source_set.strip().split(" ")[0])
    for value in values:
        if value and value not in seen and re.search(r"circuit|track|lusail|qatar|map", value, re.I):
            seen.add(value)
            print(image.get("alt", ""), value)
for source in re.findall(r"https://media\.formula1\.com/[^\"'\\ ]+", str(soup)):
    if re.search(r"circuit|track|lusail|qatar|map", source, re.I) and source not in seen:
        seen.add(source)
        print("RAW", source[:1000])
