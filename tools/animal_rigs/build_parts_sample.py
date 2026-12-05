"""Build the standalone ten-animal review from the sample rigs and sampled meshes."""
from __future__ import annotations

import base64
import hashlib
import io
import json
import os
import subprocess
import sys
import zipfile
from pathlib import Path
from xml.etree import ElementTree

import numpy as np
from PIL import Image


HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
ACTIONS = ("idle", "move", "attack", "reveal", "celebrate")
PARTS_FIRST = "--parts-first" in sys.argv
SAMPLE = ROOT / "output" / ("animal_parts_redraw" if PARTS_FIRST else "animal_parts_sample")
IDS = ("rabbit", "mouse", "sparrow", "frog", "chicken", "pigeon", "hamster", "cat", "dog", "dolphin")


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def png_uri(image: Image.Image) -> str:
    encoded = io.BytesIO()
    image.save(encoded, "PNG", optimize=True)
    return "data:image/png;base64," + base64.b64encode(encoded.getvalue()).decode()


def motion_bounds(rig: dict, parts: list, texture: Image.Image) -> dict:
    """Frame all painted texels through the sampled mesh, including thrown props."""
    alpha = np.asarray(texture.getchannel("A"))
    uv = np.asarray(rig["uv"]).reshape(-1, 2) * np.asarray(texture.size)
    indices = np.asarray(rig["indices"])
    frames = {name: np.frombuffer(base64.b64decode(clip["vertices"]), dtype="<i2").reshape(-1, len(uv), 2) / 16
              for name, clip in rig["actions"].items()}
    totals = {k: [np.inf, np.inf, -np.inf, -np.inf] for k in frames}
    for part in parts:
        bounds = {k: [np.inf, np.inf, -np.inf, -np.inf] for k in frames}
        for tri in indices[part["first"]:part["first"] + part["count"]].reshape(-1, 3):
            p, q, r = uv[tri]
            left, top = np.maximum(np.floor(uv[tri].min(axis=0)).astype(int), 0)
            right, bottom = np.minimum(np.ceil(uv[tri].max(axis=0)).astype(int), texture.size)
            yy, xx = np.nonzero(alpha[top:bottom, left:right] > 4)
            if not len(xx):
                continue
            dx, dy = xx + left + .5 - p[0], yy + top + .5 - p[1]
            ab, ac = q - p, r - p
            det = ab[0] * ac[1] - ab[1] * ac[0]
            if abs(det) < 1e-8:
                continue
            u = (dx * ac[1] - dy * ac[0]) / det
            v = (ab[0] * dy - ab[1] * dx) / det
            inside = (u >= -1e-7) & (v >= -1e-7) & (u + v <= 1.0000001)
            if not inside.any():
                continue
            # Keep the two outer painted texels per scanline. Affine extrema
            # occur on these endpoints, even after a rotating attachment bends.
            rows, us, vs = yy[inside], u[inside], v[inside]
            starts = np.flatnonzero(np.r_[True, rows[1:] != rows[:-1]])
            ends = np.r_[starts[1:] - 1, len(rows) - 1]
            use = np.unique(np.r_[starts, ends])
            weights = np.column_stack((1 - us[use] - vs[use], us[use], vs[use]))
            for action, poses in frames.items():
                projected = weights @ poses[:, tri, :]
                lo, hi = projected.min(axis=(0, 1)), projected.max(axis=(0, 1))
                b = bounds[action]
                b[:] = [min(b[0], lo[0]), min(b[1], lo[1]), max(b[2], hi[0]), max(b[3], hi[1])]
        part["view_bounds"] = {}
        for action, b in bounds.items():
            if not np.isfinite(b).all():
                raise ValueError("Part has no painted triangles: " + part["name"])
            l, t = np.floor(b[:2]) - 2
            r, d = np.ceil(b[2:]) + 2
            part["view_bounds"][action] = [int(l), int(t), int(r-l), int(d-t)]
            whole = totals[action]
            whole[:] = [min(whole[0], l), min(whole[1], t), max(whole[2], r), max(whole[3], d)]
    return {k: [int(l), int(t), int(r-l), int(d-t)] for k, (l, t, r, d) in totals.items()}


def build(sdk: str) -> None:
    rigs = SAMPLE / "runtime"
    cards = {card["id"]: card for card in json.loads((ROOT / "runtime/config/cards.json").read_bytes())}
    supplied = json.loads((HERE / "landmarks.json").read_bytes())["animals"]
    authored_parts = {}
    for file in sorted(HERE.glob("part_outlines*.json")):
        authored_parts.update(json.loads(file.read_bytes()))
    caps = HERE / "component_caps.json"
    component_caps = json.loads(caps.read_bytes()) if caps.exists() else {}
    inspected = json.loads(subprocess.check_output(
        ["node", str(HERE / "export_joint_tracks.mjs"), sdk, str(SAMPLE), *IDS], cwd=ROOT))
    animals, pictures = [], []
    for card_id in IDS:
        card = cards[card_id]
        raw = (rigs / f"{card_id}.json").read_bytes()
        rig = json.loads(raw)
        expected = set(ACTIONS) | ({"signature"} if PARTS_FIRST else set())
        if rig["texture"] != card["art_path"] or set(rig["actions"]) != expected:
            raise ValueError(f"Incomplete runtime binding for {card_id}")
        art = (ROOT / rig["texture"].removeprefix("res://")).read_bytes()
        if digest(art) != supplied[card_id]["source_sha256"]:
            raise ValueError(f"Portrait changed since authoring for {card_id}")
        x, y, w, h = rig["bounds"]
        with Image.open(rigs / Path(rig["atlas_texture"]).name) as image:
            pictures.append(image.convert("RGBA"))
        skeleton = inspected[card_id]
        part_specs = {part["name"]: part for part in authored_parts.get(card_id, [])}
        capped = {entry["part"] for entry in component_caps.get(card_id, [])}
        painted_svg = HERE / "sample_art" / (card_id + ".svg")
        painted = {g.attrib["id"] for g in ElementTree.parse(painted_svg).getroot().findall("{http://www.w3.org/2000/svg}g")} if painted_svg.exists() else set()
        with zipfile.ZipFile(SAMPLE / "rigs" / (card_id + ".rigby")) as work:
            for part in skeleton["parts"]:
                spec = part_specs.get(part["name"], {})
                if PARTS_FIRST:
                    part["artwork"] = "从部件原画单独绘制"
                    part["source_png"] = "pieces/"+card_id+"/"+part["name"]+".png"
                    if not (SAMPLE/part["source_png"]).is_file():
                        raise ValueError("Missing original piece: " + part["source_png"])
                elif part["name"] in painted:
                    part["artwork"] = "完整轮廓重绘"
                elif spec.get("hidden"):
                    part["artwork"] = "遮挡处补绘"
                elif part["name"] in capped:
                    part["artwork"] = "独立拆件与接缝补绘"
                elif part["name"] == "body" and "atlas_texture" in rig:
                    part["artwork"] = "躯干与接缝补色"
                elif spec:
                    part["artwork"] = "原画拆件"
                else:
                    part["artwork"] = "工程图层"
                with Image.open(io.BytesIO(work.read("images/" + part["image"] + ".png"))) as image:
                    thumb = image.convert("RGBA")
                    visible = thumb.getchannel("A").getbbox()
                    if not visible:
                        raise ValueError(f"Empty part: {card_id}/{part['name']}")
                    thumb = thumb.crop(visible)
                    thumb.thumbnail((112, 112), Image.Resampling.LANCZOS)
                    part["thumb"] = png_uri(thumb)
        view_bounds = motion_bounds(rig, skeleton["parts"], pictures[-1])
        animals.append(dict(id=card_id, name=card["name"], rig_sha256=digest(raw),
                            source_sha256=digest(art), uv=rig["uv"], indices=rig["indices"],
                            actions=rig["actions"], draw_size=[w, h], skeleton=skeleton, view_bounds=view_bounds,
                            signature=rig.get("signature"),
                            fully_redrawn=PARTS_FIRST or bool(painted),
                            original_png=base64.b64encode(art).decode()))
    if len(animals) != 10 or list(inspected) != list(IDS):
        raise ValueError("Expected the ten named review animals")

    # Page big rosters so each upload fits WebGL's portable 2048px limit.
    width, x, y, row_h = 2048, 2, 2, 0
    heights = []
    for i in sorted(range(len(pictures)), key=lambda n: -pictures[n].height):
        w, h = pictures[i].size
        if max(w, h) + 4 > width:
            raise ValueError(f"Oversized character texture: {animals[i]['id']}")
        if x + w + 2 > width:
            x, y, row_h = 2, y + row_h + 4, 0
        if y + h + 2 > width:
            heights.append(min(width, y + row_h + 2))
            x, y, row_h = 2, 2, 0
        animals[i]["atlas_page"] = len(heights)
        animals[i]["atlas_rect"] = [x, y, w, h]
        x += w + 4
        row_h = max(row_h, h)
    heights.append(y + row_h + 2)
    atlases = [Image.new("RGBA", (width, height)) for height in heights]
    for animal, picture in zip(animals, pictures):
        atlases[animal["atlas_page"]].paste(picture, tuple(animal["atlas_rect"][:2]))
    payload = {"atlas": png_uri(atlases[0]), "extra_atlases": [png_uri(a) for a in atlases[1:]], "animals": animals}
    template = (HERE / "parts_sample.template.html").read_text(encoding="utf-8")
    if PARTS_FIRST:
        template = template.replace("动物拆件样板","动物招牌动作").replace(
            '<button data-action="celebrate" aria-pressed="true">','<button data-action="signature" aria-pressed="true">招牌技</button><button data-action="celebrate" aria-pressed="false">').replace(
            '<span id="hint">','<label><input id="show-trails" type="checkbox" checked> 动作轨迹</label><span id="hint">').replace(
            '<span class="count">','<a class="reel" href="signature-reel.mp4">播放十招合辑</a><span class="count">').replace(
            '<a id="source-rig">', '<a id="painted-sheet" target="_blank" rel="noopener">打开完整部件原画</a><a id="source-rig">').replace(
            '$("#source-rig").href=', '$("#painted-sheet").href="sheets/"+animal.id+".png"; $("#source-rig").href=')
    paw = base64.b64encode((ROOT / "assets/ui/approved/paw.svg").read_bytes()).decode()
    document = template.replace("__PAW__", "data:image/svg+xml;base64," + paw)
    document = document.replace("__SHEET_DATA__", json.dumps(payload, ensure_ascii=False, separators=(",", ":")))
    destination = SAMPLE / "index.html"
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_text(document, encoding="utf-8", newline="\n")
    print(f"{destination} | {len(animals)} animals | {destination.stat().st_size:,} bytes")


if __name__ == "__main__":
    sdk = sys.argv[1] if len(sys.argv) > 1 else os.environ.get("RIGBY_HOME")
    if not sdk:
        raise SystemExit("Pass the official Rigby2D installation directory or set RIGBY_HOME.")
    build(sdk)
