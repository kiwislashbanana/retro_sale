from __future__ import annotations

from pathlib import Path

import joblib
import numpy as np
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import classification_report
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import StandardScaler

from image_classifier import LABELS, MODEL_PATH, extract_image_features


DATASET_DIR = Path(__file__).resolve().parent / "image_dataset"
SUPPORTED_EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp"}


def iter_images():
    for label in LABELS:
        label_dir = DATASET_DIR / label
        if not label_dir.exists():
            continue
        for path in label_dir.rglob("*"):
            if path.suffix.lower() in SUPPORTED_EXTENSIONS:
                yield label, path


def main():
    features = []
    labels = []

    for label, path in iter_images():
        try:
            features.append(extract_image_features(path))
            labels.append(label)
        except Exception as error:
            print(f"Skipped {path}: {error}")

    if len(labels) < 12:
        raise RuntimeError(
            "Not enough training images. Add at least 3 images per class into "
            "ml/image_dataset/{working_console,shell_only,damaged,suspicious}."
        )

    missing_labels = sorted(set(LABELS) - set(labels))
    if missing_labels:
        raise RuntimeError(f"Missing image classes: {', '.join(missing_labels)}")

    x = np.vstack(features)
    y = np.asarray(labels)

    x_train, x_test, y_train, y_test = train_test_split(
        x,
        y,
        test_size=0.25,
        random_state=42,
        stratify=y,
    )

    model = Pipeline(
        steps=[
            ("scaler", StandardScaler()),
            (
                "classifier",
                LogisticRegression(max_iter=2000, class_weight="balanced"),
            ),
        ]
    )
    model.fit(x_train, y_train)

    print(classification_report(y_test, model.predict(x_test), zero_division=0))

    MODEL_PATH.parent.mkdir(parents=True, exist_ok=True)
    joblib.dump(model, MODEL_PATH)
    print(f"Saved image model to {MODEL_PATH}")


if __name__ == "__main__":
    main()
