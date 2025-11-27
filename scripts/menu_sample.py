from __future__ import annotations

import json
from pathlib import Path

SOURCE = Path("remote_data/publish.wwwroot.menu.json")
TARGET = Path("remote_data/menu.sample.txt")


def main() -> None:
    data = json.loads(SOURCE.read_text(encoding="utf-8-sig"))
    lines = []
    for item in data[:10]:
        lines.append(
            f"{item['category']}: {item['name']} — {item['price']} ({item['weight']})"
        )
    TARGET.write_text("\n".join(lines), encoding="utf-8")


if __name__ == "__main__":
    main()

