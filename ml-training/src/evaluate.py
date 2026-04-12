"""
evaluate.py

Evaluates MobileNetV2 and ResNet50 on the Food-101 official test split.

Run from the ml-training/ project root:
    python -m src.evaluate

Outputs (outputs/logs/):
    accuracy_comparison.csv        top-1 and top-5 accuracy per model
    inference_time_comparison.csv  average inference time per image (ms)
    model_size_comparison.csv      checkpoint file size (MB)
    per_class_accuracy.csv         per-class top-1 accuracy for both models
"""

import csv
import os
import time
from pathlib import Path

import torch
import torch.nn as nn
from torch.utils.data import DataLoader
import torchvision.models as models

from src.datasets import get_datasets

# ── paths ─────────────────────────────────────────────────────────────────────

PROJECT_ROOT    = Path(__file__).resolve().parent.parent
CHECKPOINTS_DIR = PROJECT_ROOT / "outputs" / "checkpoints"
LOGS_DIR        = PROJECT_ROOT / "outputs" / "logs"
LOGS_DIR.mkdir(parents=True, exist_ok=True)

# ── constants ─────────────────────────────────────────────────────────────────

NUM_CLASSES = 101
BATCH_SIZE  = 32
NUM_WORKERS = 2

CHECKPOINTS = {
    "MobileNetV2": CHECKPOINTS_DIR / "mobilenetv2_food101_best.pth",
    "ResNet50":    CHECKPOINTS_DIR / "resnet50_food101_best.pth",
}

# ── device ────────────────────────────────────────────────────────────────────

def get_device() -> torch.device:
    if torch.cuda.is_available():
        return torch.device("cuda")
    if torch.backends.mps.is_available():
        return torch.device("mps")
    return torch.device("cpu")

# ── model builders ────────────────────────────────────────────────────────────
# Mirror the architectures from train.py / train_resnet50.py exactly.

def build_mobilenetv2() -> nn.Module:
    model = models.mobilenet_v2(weights=None)
    model.classifier[1] = nn.Linear(model.last_channel, NUM_CLASSES)
    return model

def build_resnet50() -> nn.Module:
    model = models.resnet50(weights=None)
    model.fc = nn.Linear(model.fc.in_features, NUM_CLASSES)
    return model

BUILDERS = {
    "MobileNetV2": build_mobilenetv2,
    "ResNet50":    build_resnet50,
}

# ── helpers ───────────────────────────────────────────────────────────────────

def load_model(name: str, device: torch.device) -> nn.Module:
    model = BUILDERS[name]()
    state_dict = torch.load(
        CHECKPOINTS[name], map_location=device, weights_only=True
    )
    model.load_state_dict(state_dict)
    model.to(device)
    model.eval()
    return model


def sync_device(device: torch.device) -> None:
    """Block until all pending device ops complete so timing is accurate."""
    if device.type == "cuda":
        torch.cuda.synchronize()
    elif device.type == "mps":
        torch.mps.synchronize()


def checkpoint_size_mb(name: str) -> float:
    return os.path.getsize(CHECKPOINTS[name]) / (1024 ** 2)

# ── evaluation loop ───────────────────────────────────────────────────────────

def evaluate(model: nn.Module, loader: DataLoader, classes: list, device: torch.device):
    """
    Returns
    -------
    top1_acc      : float  – fraction of top-1 correct predictions
    top5_acc      : float  – fraction of top-5 correct predictions
    avg_time_ms   : float  – average inference time per image (milliseconds)
    per_class_acc : dict   – {class_name: top-1 accuracy float}
    """
    correct1 = correct5 = total = 0
    total_time = 0.0

    per_class_correct = {c: 0 for c in classes}
    per_class_total   = {c: 0 for c in classes}

    with torch.no_grad():
        for images, labels in loader:
            images = images.to(device)
            labels = labels.to(device)

            sync_device(device)
            t0 = time.perf_counter()
            logits = model(images)
            sync_device(device)
            total_time += time.perf_counter() - t0

            # top-1
            pred1 = logits.argmax(dim=1)
            correct1 += pred1.eq(labels).sum().item()

            # top-5
            _, top5_idx = logits.topk(5, dim=1)           # (B, 5)
            correct5 += top5_idx.eq(labels.unsqueeze(1)).any(dim=1).sum().item()

            # per-class
            for pred, label in zip(pred1.cpu().tolist(), labels.cpu().tolist()):
                cls = classes[label]
                per_class_total[cls]   += 1
                per_class_correct[cls] += int(pred == label)

            total += images.size(0)

    top1_acc    = correct1 / total
    top5_acc    = correct5 / total
    avg_time_ms = (total_time / total) * 1000

    per_class_acc = {
        cls: per_class_correct[cls] / per_class_total[cls]
        for cls in classes
        if per_class_total[cls] > 0
    }

    return top1_acc, top5_acc, avg_time_ms, per_class_acc

# ── CSV writers ───────────────────────────────────────────────────────────────

def write_accuracy_csv(results: dict) -> None:
    path = LOGS_DIR / "accuracy_comparison.csv"
    with open(path, "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["model", "top1_accuracy", "top5_accuracy"])
        for name, r in results.items():
            w.writerow([name, f"{r['top1']:.4f}", f"{r['top5']:.4f}"])
    print(f"  Saved {path.name}")


def write_inference_time_csv(results: dict) -> None:
    path = LOGS_DIR / "inference_time_comparison.csv"
    with open(path, "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["model", "avg_inference_time_ms_per_image"])
        for name, r in results.items():
            w.writerow([name, f"{r['time_ms']:.4f}"])
    print(f"  Saved {path.name}")


def write_model_size_csv(results: dict) -> None:
    path = LOGS_DIR / "model_size_comparison.csv"
    with open(path, "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["model", "checkpoint_size_mb"])
        for name, r in results.items():
            w.writerow([name, f"{r['size_mb']:.2f}"])
    print(f"  Saved {path.name}")


def write_per_class_csv(all_per_class: dict, classes: list) -> None:
    path = LOGS_DIR / "per_class_accuracy.csv"
    model_names = list(all_per_class.keys())
    with open(path, "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["class"] + model_names)
        for cls in classes:
            row = [cls] + [
                f"{all_per_class[m].get(cls, 0.0):.4f}" for m in model_names
            ]
            w.writerow(row)
    print(f"  Saved {path.name}")

# ── main ──────────────────────────────────────────────────────────────────────

def main() -> None:
    device = get_device()
    print(f"Device : {device}")

    _, test_dataset = get_datasets()
    classes = test_dataset.classes
    print(f"Test   : {len(test_dataset)} samples, {len(classes)} classes")

    loader = DataLoader(
        test_dataset,
        batch_size=BATCH_SIZE,
        shuffle=False,
        num_workers=NUM_WORKERS,
        pin_memory=torch.cuda.is_available(),
    )

    results      = {}
    all_per_class = {}

    for name in CHECKPOINTS:
        print(f"\n── {name} ──────────────────────────────────")
        model = load_model(name, device)

        top1, top5, time_ms, per_class = evaluate(model, loader, classes, device)
        size_mb = checkpoint_size_mb(name)

        results[name]       = {"top1": top1, "top5": top5,
                                "time_ms": time_ms, "size_mb": size_mb}
        all_per_class[name] = per_class

        print(f"  Top-1 accuracy : {top1*100:.2f}%")
        print(f"  Top-5 accuracy : {top5*100:.2f}%")
        print(f"  Avg time/image : {time_ms:.3f} ms")
        print(f"  Checkpoint size: {size_mb:.2f} MB")

    print("\n── Saving CSVs ─────────────────────────────")
    write_accuracy_csv(results)
    write_inference_time_csv(results)
    write_model_size_csv(results)
    write_per_class_csv(all_per_class, classes)

    print("\nDone.")


if __name__ == "__main__":
    main()
