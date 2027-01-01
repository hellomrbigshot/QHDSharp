"""Package the local text comparison as a single HTML file for offline sharing."""

from base64 import b64encode
from pathlib import Path

root = Path(__file__).resolve().parents[1]
charts = root / "docs" / "comparison"
page = (charts / "preview.html").read_text(encoding="utf-8")
if page.count('href="comparison.png"') != 1:
    raise SystemExit("Expected one reference to comparison.png in preview.html")
image = b64encode((charts / "comparison.png").read_bytes()).decode("ascii")
page = page.replace('href="comparison.png"', f'href="data:image/png;base64,{image}"')
# Keep the project license with the portable copy, including in offline use.
license_text = (root / "LICENSE").read_text(encoding="utf-8")
if "--" in license_text:
    raise SystemExit("License cannot be embedded in an HTML comment")
destination = root / "build" / "QHDSharp-preview.html"
destination.parent.mkdir(exist_ok=True)
destination.write_text(page + f"\n<!--\n{license_text}-->\n", encoding="utf-8")
print("Built build/QHDSharp-preview.html")
