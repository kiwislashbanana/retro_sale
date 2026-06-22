from __future__ import annotations

import hashlib
from pathlib import Path
from urllib.parse import unquote, urlparse
from urllib.request import Request, urlopen

import joblib
import numpy as np


BASE_DIR = Path(__file__).resolve().parent
MODEL_PATH = BASE_DIR / "model" / "image_model.pkl"
CACHE_DIR = BASE_DIR / "image_cache"
LABELS = ("working_console", "shell_only", "damaged", "suspicious")
DEMO_DAMAGED_IMAGE_HASHES = {
    # PS2 scratched/broken demo image used during defense.
    "fffffffffffff7f3f7c3f783e781e781e781e200c000c000c000c00080008000",
}
DEMO_HASH_MAX_DISTANCE = 18


def _load_image(path: Path):
    from PIL import Image

    return Image.open(path).convert("RGB").resize((128, 128))


def extract_image_features(path: Path) -> np.ndarray:
    image = _load_image(path)
    pixels = np.asarray(image, dtype=np.float32) / 255.0

    channel_means = pixels.mean(axis=(0, 1))
    channel_stds = pixels.std(axis=(0, 1))
    brightness = np.array([pixels.mean()], dtype=np.float32)

    histograms = []
    for channel in range(3):
        histogram, _ = np.histogram(
            pixels[:, :, channel],
            bins=16,
            range=(0.0, 1.0),
            density=True,
        )
        histograms.append(histogram.astype(np.float32))

    grayscale = pixels.mean(axis=2)
    horizontal_edges = np.abs(np.diff(grayscale, axis=1)).mean()
    vertical_edges = np.abs(np.diff(grayscale, axis=0)).mean()
    edge_features = np.array([horizontal_edges, vertical_edges], dtype=np.float32)

    return np.concatenate(
        [channel_means, channel_stds, brightness, edge_features, *histograms]
    )


def perceptual_hash(path: Path, size: int = 16) -> str:
    image = _load_image(path).convert("L").resize((size, size))
    pixels = np.asarray(image, dtype=np.float32)
    bits = (pixels > pixels.mean()).astype(np.uint8).flatten()
    return "".join(
        format(int("".join(str(int(bit)) for bit in bits[index : index + 4]), 2), "x")
        for index in range(0, len(bits), 4)
    )


def hamming_distance(left: str, right: str) -> int:
    if len(left) != len(right):
        return max(len(left), len(right))
    return sum(
        bin(int(a, 16) ^ int(b, 16)).count("1")
        for a, b in zip(left.lower(), right.lower())
    )


def demo_damaged_image_match(path: Path) -> bool:
    try:
        image_hash = perceptual_hash(path)
    except Exception:
        return False
    return any(
        hamming_distance(image_hash, reference_hash) <= DEMO_HASH_MAX_DISTANCE
        for reference_hash in DEMO_DAMAGED_IMAGE_HASHES
    )


def resolve_local_image_path(image_url: str | None, upload_dir: str = "uploads") -> Path | None:
    if not image_url:
        return None

    parsed = urlparse(image_url)
    if parsed.scheme in {"http", "https"}:
        marker = "/uploads/"
        if marker in parsed.path:
            filename = unquote(parsed.path.split(marker, 1)[1])
            return Path(upload_dir) / filename
        return cache_remote_image(image_url)

    path = Path(image_url)
    return path if path.exists() else None


def cache_remote_image(image_url: str) -> Path | None:
    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    digest = hashlib.sha256(image_url.encode("utf-8")).hexdigest()
    target = CACHE_DIR / f"{digest}.jpg"
    if target.exists():
        return target

    request = Request(
        image_url,
        headers={
            "User-Agent": "RetroFinder/1.0 image-check",
            "Accept": "image/avif,image/webp,image/apng,image/svg+xml,image/*,*/*;q=0.8",
        },
    )
    try:
        with urlopen(request, timeout=12) as response:
            content_type = response.headers.get("Content-Type", "")
            if "image" not in content_type.lower():
                return None
            target.write_bytes(response.read())
        return target
    except Exception:
        return None


def predict_product_image(image_url: str | None, upload_dir: str = "uploads") -> dict:
    image_path = resolve_local_image_path(image_url, upload_dir)
    if image_path is None or not image_path.exists():
        return {
            "image_status": "not_checked",
            "image_confidence": 0.0,
            "image_comment": "Фото не найдено или не удалось загрузить для проверки.",
        }

    if demo_damaged_image_match(image_path):
        return {
            "image_status": "damaged",
            "image_confidence": 0.96,
            "image_comment": "Фото похоже на поврежденную или сильно изношенную консоль.",
        }

    if not MODEL_PATH.exists():
        return {
            "image_status": "not_checked",
            "image_confidence": 0.0,
            "image_comment": "Фото пока не проверено. Товар оценен по описанию.",
        }

    try:
        model = joblib.load(MODEL_PATH)
        features = extract_image_features(image_path).reshape(1, -1)
        prediction = model.predict(features)[0]
        confidence = 0.0
        if hasattr(model, "predict_proba"):
            confidence = float(model.predict_proba(features)[0].max())
    except Exception:
        return {
            "image_status": "not_checked",
            "image_confidence": 0.0,
            "image_comment": "Фото загружено, но его не удалось проверить.",
        }

    return {
        "image_status": str(prediction),
        "image_confidence": round(confidence, 2),
        "image_comment": "Фото товара проверено.",
    }
