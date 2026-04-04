import time
import csv
from pathlib import Path

import torch
import torch.nn as nn
import torch.optim as optim
from torch.utils.data import DataLoader
import torchvision.models as models
from tqdm import tqdm

from src.datasets import get_datasets


PROJECT_ROOT = Path(__file__).resolve().parent.parent
OUTPUTS_DIR = PROJECT_ROOT / "outputs"
CHECKPOINTS_DIR = OUTPUTS_DIR / "checkpoints"
LOGS_DIR = OUTPUTS_DIR / "logs"

CHECKPOINTS_DIR.mkdir(parents=True, exist_ok=True)
LOGS_DIR.mkdir(parents=True, exist_ok=True)

FINAL_CHECKPOINT_PATH = CHECKPOINTS_DIR / "mobilenetv2_food101.pth"
BEST_CHECKPOINT_PATH = CHECKPOINTS_DIR / "mobilenetv2_food101_best.pth"
CSV_LOG_PATH = LOGS_DIR / "mobilenetv2_training_log.csv"


def get_device():
    if torch.cuda.is_available():
        return torch.device("cuda")
    if torch.backends.mps.is_available():
        return torch.device("mps")
    return torch.device("cpu")


def freeze_backbone(model):
    for param in model.features.parameters():
        param.requires_grad = False
    for param in model.classifier.parameters():
        param.requires_grad = True


def unfreeze_all(model):
    for param in model.parameters():
        param.requires_grad = True


def train_epoch(model, loader, criterion, optimizer, device):
    model.train()

    running_loss = 0.0
    correct = 0
    total = 0

    progress_bar = tqdm(loader, desc="Training", leave=False, dynamic_ncols=True)

    for images, labels in progress_bar:
        images = images.to(device)
        labels = labels.to(device)

        optimizer.zero_grad()
        outputs = model(images)
        loss = criterion(outputs, labels)
        loss.backward()
        optimizer.step()

        running_loss += loss.item() * images.size(0)

        _, predicted = outputs.max(1)
        correct += predicted.eq(labels).sum().item()
        total += labels.size(0)

        current_loss = running_loss / total
        current_acc = correct / total

        progress_bar.set_postfix({
            "loss": f"{current_loss:.4f}",
            "acc": f"{current_acc:.4f}"
        })

    return running_loss / total, correct / total


def evaluate(model, loader, criterion, device):
    model.eval()

    running_loss = 0.0
    correct = 0
    total = 0

    progress_bar = tqdm(loader, desc="Validation", leave=False, dynamic_ncols=True)

    with torch.no_grad():
        for images, labels in progress_bar:
            images = images.to(device)
            labels = labels.to(device)

            outputs = model(images)
            loss = criterion(outputs, labels)

            running_loss += loss.item() * images.size(0)

            _, predicted = outputs.max(1)
            correct += predicted.eq(labels).sum().item()
            total += labels.size(0)

    return running_loss / total, correct / total


def create_csv_log():
    with open(CSV_LOG_PATH, "w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow([
            "epoch",
            "phase",
            "train_loss",
            "train_accuracy",
            "val_loss",
            "val_accuracy",
            "epoch_time_seconds",
            "learning_rate"
        ])


def append_csv_log(epoch, phase, train_loss, train_acc, val_loss, val_acc, epoch_time, lr):
    with open(CSV_LOG_PATH, "a", newline="") as f:
        writer = csv.writer(f)
        writer.writerow([
            epoch,
            phase,
            train_loss,
            train_acc,
            val_loss,
            val_acc,
            epoch_time,
            lr
        ])


def main():
    device = get_device()
    print(f"\nUsing device: {device}")

    train_dataset, test_dataset = get_datasets()

    print(f"Train dataset size: {len(train_dataset)}")
    print(f"Test dataset size: {len(test_dataset)}")
    print(f"Number of classes: {len(train_dataset.classes)}")

    train_loader = DataLoader(
        train_dataset,
        batch_size=32,
        shuffle=True,
        num_workers=2,
        pin_memory=torch.cuda.is_available()
    )

    test_loader = DataLoader(
        test_dataset,
        batch_size=32,
        shuffle=False,
        num_workers=2,
        pin_memory=torch.cuda.is_available()
    )

    model = models.mobilenet_v2(weights=models.MobileNet_V2_Weights.DEFAULT)
    model.classifier[1] = nn.Linear(model.last_channel, 101)
    model = model.to(device)

    criterion = nn.CrossEntropyLoss()

    warmup_epochs = 3
    finetune_epochs = 17
    total_epochs = warmup_epochs + finetune_epochs

    best_val_acc = 0.0

    create_csv_log()

    print("\nStarting MobileNetV2 training...")
    print(f"Warm-up epochs: {warmup_epochs}")
    print(f"Fine-tuning epochs: {finetune_epochs}")
    print(f"Total epochs: {total_epochs}\n")

    total_start_time = time.time()

    freeze_backbone(model)
    optimizer = optim.Adam(model.classifier.parameters(), lr=0.001)

    for epoch in range(warmup_epochs):
        epoch_number = epoch + 1
        epoch_start_time = time.time()

        print(f"\n{'=' * 60}")
        print(f"Epoch {epoch_number}/{total_epochs} - Phase: classifier_warmup")
        print(f"{'=' * 60}")

        train_loss, train_acc = train_epoch(model, train_loader, criterion, optimizer, device)
        val_loss, val_acc = evaluate(model, test_loader, criterion, device)

        epoch_time = time.time() - epoch_start_time
        lr = optimizer.param_groups[0]["lr"]

        append_csv_log(
            epoch_number,
            "classifier_warmup",
            train_loss,
            train_acc,
            val_loss,
            val_acc,
            epoch_time,
            lr
        )

        if val_acc > best_val_acc:
            best_val_acc = val_acc
            torch.save(model.state_dict(), BEST_CHECKPOINT_PATH)

        print(f"Train Loss: {train_loss:.4f}")
        print(f"Train Acc : {train_acc:.4f}")
        print(f"Val Loss  : {val_loss:.4f}")
        print(f"Val Acc   : {val_acc:.4f}")
        print(f"Epoch time: {epoch_time / 60:.2f} minutes")
        print(f"Best Val Acc so far: {best_val_acc:.4f}")

    unfreeze_all(model)
    optimizer = optim.Adam(model.parameters(), lr=0.0003)

    for epoch in range(finetune_epochs):
        epoch_number = warmup_epochs + epoch + 1
        epoch_start_time = time.time()

        print(f"\n{'=' * 60}")
        print(f"Epoch {epoch_number}/{total_epochs} - Phase: full_finetune")
        print(f"{'=' * 60}")

        train_loss, train_acc = train_epoch(model, train_loader, criterion, optimizer, device)
        val_loss, val_acc = evaluate(model, test_loader, criterion, device)

        epoch_time = time.time() - epoch_start_time
        lr = optimizer.param_groups[0]["lr"]

        append_csv_log(
            epoch_number,
            "full_finetune",
            train_loss,
            train_acc,
            val_loss,
            val_acc,
            epoch_time,
            lr
        )

        if val_acc > best_val_acc:
            best_val_acc = val_acc
            torch.save(model.state_dict(), BEST_CHECKPOINT_PATH)

        print(f"Train Loss: {train_loss:.4f}")
        print(f"Train Acc : {train_acc:.4f}")
        print(f"Val Loss  : {val_loss:.4f}")
        print(f"Val Acc   : {val_acc:.4f}")
        print(f"Epoch time: {epoch_time / 60:.2f} minutes")
        print(f"Best Val Acc so far: {best_val_acc:.4f}")

    total_training_time = time.time() - total_start_time

    torch.save(model.state_dict(), FINAL_CHECKPOINT_PATH)

    print(f"\nTraining finished.")
    print(f"Total training time: {total_training_time / 60:.2f} minutes")
    print(f"Final model saved to: {FINAL_CHECKPOINT_PATH}")
    print(f"Best model saved to: {BEST_CHECKPOINT_PATH}")
    print(f"CSV log saved to: {CSV_LOG_PATH}")
    print(f"Best validation accuracy achieved: {best_val_acc:.4f}")


if __name__ == "__main__":
    main()