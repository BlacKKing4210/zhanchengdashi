"""Build the self-contained offline comparison board from the shipped pose samples."""
from __future__ import annotations

import base64
import hashlib
import io
import json
from pathlib import Path

from PIL import Image


HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
ACTIONS = ("idle", "move", "attack", "reveal")


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def build() -> None:
    rigs = ROOT / "assets/animal_rigs"
    cards = json.loads((ROOT / "runtime/config/cards.json").read_bytes())
    supplied = json.loads((HERE / "landmarks.json").read_bytes())["animals"]
    animals, pictures = [], []
    for card in cards:
        card_id = card["id"]
        if card_id not in supplied:
            continue
        raw = (rigs / f"{card_id}.json").read_bytes()
        rig = json.loads(raw)
        if rig["texture"] != card["art_path"] or set(rig["actions"]) != set(ACTIONS):
            raise ValueError(f"Incomplete runtime binding for {card_id}")
        art = (ROOT / rig["texture"].removeprefix("res://")).read_bytes()
        if digest(art) != supplied[card_id]["source_sha256"]:
            raise ValueError(f"Portrait changed since authoring for {card_id}")
        x, y, w, h = rig["bounds"]
        with Image.open(io.BytesIO(art)) as image:
            pictures.append(image.convert("RGBA").crop((x, y, x + w, y + h)))
        animals.append(dict(id=card_id, name=card["name"], rig_sha256=digest(raw),
                            source_sha256=digest(art), uv=rig["uv"], indices=rig["indices"],
                            actions=rig["actions"]))
    if len(animals) != len(supplied) or len(supplied) != 40:
        raise ValueError("Expected the complete supplied cast")

    # One texture for all meshes. Sort only the packing order, keeping roster order intact.
    width, x, y, row_h = 2048, 2, 2, 0
    for i in sorted(range(len(pictures)), key=lambda n: -pictures[n].height):
        w, h = pictures[i].size
        if x + w + 2 > width:
            x, y, row_h = 2, y + row_h + 4, 0
        animals[i]["atlas_rect"] = [x, y, w, h]
        x += w + 4
        row_h = max(row_h, h)
    atlas = Image.new("RGBA", (width, y + row_h + 2))
    for animal, picture in zip(animals, pictures):
        atlas.paste(picture, tuple(animal["atlas_rect"][:2]))
    encoded = io.BytesIO()
    atlas.save(encoded, "PNG", optimize=True)
    payload = {"atlas": "data:image/png;base64," + base64.b64encode(encoded.getvalue()).decode(),
               "animals": animals}
    template = (HERE / "compare.template.html").read_text(encoding="utf-8")
    paw = base64.b64encode((ROOT / "assets/ui/approved/paw.svg").read_bytes()).decode()
    document = template.replace("__PAW__", "data:image/svg+xml;base64," + paw)
    document = document.replace("__SHEET_DATA__", json.dumps(payload, ensure_ascii=False, separators=(",", ":")))
    destination = ROOT / "output/animal_motion_compare/index.html"
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_text(document, encoding="utf-8", newline="\n")
    print(f"{destination} | {len(animals)} animals | {destination.stat().st_size:,} bytes")


if __name__ == "__main__":
    build()
