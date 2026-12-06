"""Bake the continuous deformation cage and its revealed surface colours from the editable parts."""
import base64
import io
import json
import math

import numpy as np
from PIL import Image, ImageFilter


def encoded(array):
    return base64.b64encode(array.tobytes()).decode("ascii")


def bake(directory, form):
    source = Image.open(directory / "original.png").convert("RGBA")
    labels = np.array(Image.open(directory / form["labelMap"]))[:, :, 0]
    width, height = source.size
    # The distal feather/toe needs several vertices across its length, including
    # transparent neighbours so subpixel antialiasing travels with the outline.
    step = max(width, height) / 34
    cols, rows = math.ceil(width / step), math.ceil(height / step)
    px = np.linspace(0, width - 1, cols + 1).round().astype(int)
    py = np.linspace(0, height - 1, rows + 1).round().astype(int)
    grid = np.ix_(py, px)
    alpha = np.array(source.getchannel("A"))
    blur = max(2, min(width, height) * .063)
    weights = []
    all_lower = Image.new("RGBA", source.size)
    revealed = np.array(source)
    for i, part in enumerate(form["parts"]):
        own = labels == i
        field = Image.fromarray(np.where(own, alpha, 0).astype("uint8"))
        influence = np.asarray(field.filter(ImageFilter.GaussianBlur(blur)))[grid].astype(float)
        halo = np.asarray(field.filter(ImageFilter.GaussianBlur(blur * 2.4)))[grid]
        weights.append(influence + .12 * halo)
        # The visible layer owns the neutral colour. Only a *painted* lower
        # surface can supply revealed colours. Paper and transparent RGB never do.
        lower = np.asarray(all_lower)
        backing = own & (lower[:, :, 3] > 190) & (alpha > 242)
        revealed[backing, :3] = lower[backing, :3]
        all_lower.alpha_composite(Image.open(directory / (part["id"] + ".png")).convert("RGBA"), tuple(part["offset"]))
    fields = np.stack(weights, axis=-1)
    fields[:, :, 0] += .0001
    ids = np.argsort(-fields, axis=2)[:, :, :3]
    top = np.take_along_axis(fields, ids, axis=2)
    top /= top.sum(axis=2, keepdims=True)
    quant = np.floor(top * 255).astype("uint8")
    quant[:, :, 0] += (255 - quant.sum(axis=2)).astype("uint8")
    binding = np.concatenate((ids, quant), axis=2).astype("uint8")
    # A reduced, premultiplied-filtered texture for thumbnail/inspection size.
    # Embedding its bytes keeps file:// clean for canvas readback in all browsers.
    scale = min(1, 420 / max(width, height))
    size = (max(1, round(width * scale)), max(1, round(height * scale)))
    sheet = Image.new("RGBA", (size[0], size[1] * 2))
    for layer, texture in enumerate((source, Image.fromarray(revealed))):
        sheet.paste(texture.resize(size, Image.Resampling.LANCZOS), (0, layer * size[1]))
    buffer = io.BytesIO()
    sheet.save(buffer, "WEBP", quality=95, method=4, exact=True)
    return {"cols":cols, "rows":rows, "weights":encoded(binding),
            "texture":base64.b64encode(buffer.getvalue()).decode("ascii")}


def bake_gallery(output, pets):
    entries = {form["asset"]:bake(output / form["asset"], form)
               for pet in pets for form in pet["forms"] if not form.get("existing")}
    (output / "skin-data.js").write_text("window.PetSkinData=" + json.dumps(entries, separators=(",", ":")) + ";\n", encoding="utf8")
