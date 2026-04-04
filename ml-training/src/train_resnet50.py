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
LOGS_DIR = OUTPUTS_DIR / "logs"

# Google Drive checkpoint folder for Colab resume support
DRIVE_CHECKPOINTS_DIR = Path("/content/drive/MyDrive/carbometer_checkpoints")
DRIVE_CHECKPOINTS_DIR.mkdir(parents=True, exist_ok=True)

LOGS_DIR.mkdir(parents=True, exist_ok=True)

FINAL_CHECKPOINT_PATH = DRIVE_CHECKPOINTS_DIR / "resnet50_food101.pth"
BEST_CHECKPOINT_PATH = DRIVE_CHECKPOINTS_DIR / "resnet50_food101_best.pth"
RESUME_CHECKPOINT_PATH = DRIVE_CHECKPOINTS_DIR / "resnet50_food101_resume.pth"
CSV_LOG_PATH = LOGS_DIR / "resnet50_training_log.csv"


def get_device():
    if torch.cuda.is_available():
        return torch.device("cuda")
    if torch.backends.mps.is_available():
        return torch.device("mps")
    return torch.device("cpu")


def freeze_backbone(model):
    for param in model.parameters():
        param.requires_grad = False

    for param in model.fc.parameters():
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
        images = images.to(device, non_blocking=True)
        labels = labels.to(device, non_blocking=True)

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

    epoch_loss = running_loss / total
    epoch_acc = correct / total

    return epoch_loss, epoch_acc


def evaluate(model, loader, criterion, device):
    model.eval()

    running_loss = 0.0
    correct = 0
    total = 0

    progress_bar = tqdm(loader, desc="Validation", leave=False, dynamic_ncols=True)

    with torch.no_grad():
        for images, labels in progress_bar:
            images = images.to(device, non_blocking=True)
            labels = labels.to(device, non_blocking=True)

            outputs = model(images)
            loss = criterion(outputs, labels)

            running_loss += loss.item() * images.size(0)

            _, predicted = outputs.max(1)
            correct += predicted.eq(labels).sum().item()
            total += labels.size(0)

    epoch_loss = running_loss / total
    epoch_acc = correct / total

    return epoch_loss, epoch_acc


def create_csv_log_if_needed():
    if not CSV_LOG_PATH.exists():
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


def build_model(device):
    model = models.resnet50(weights=models.ResNet50_Weights.DEFAULT)
    model.fc = nn.Linear(model.fc.in_features, 101)
    model = model.to(device)
    return model


def save_resume_checkpoint(
    epoch,
    best_val_acc,
    phase,
    model,
    optimizer,
):
    checkpoint = {
        "epoch": epoch,
        "best_val_acc": best_val_acc,
        "phase": phase,
        "model_state_dict": model.state_dict(),
        "optimizer_state_dict": optimizer.state_dict(),
    }
    torch.save(checkpoint, RESUME_CHECKPOINT_PATH)


def load_resume_checkpoint_if_exists(model, device, warmup_epochs):
    if not RESUME_CHECKPOINT_PATH.exists():
        return None

    print(f"\nFound resume checkpoint: {RESUME_CHECKPOINT_PATH}")
    checkpoint = torch.load(RESUME_CHECKPOINT_PATH, map_location=device)

    model.load_state_dict(checkpoint["model_state_dict"])

    start_epoch = checkpoint["epoch"] + 1
    best_val_acc = checkpoint["best_val_acc"]
    saved_phase = checkpoint["phase"]

    print(f"Resuming from epoch {start_epoch}")
    print(f"Saved phase: {saved_phase}")
    print(f"Best validation accuracy so far: {best_val_acc:.4f}")

    if start_epoch <= warmup_epochs:
        phase = "classifier_warmup"
        freeze_backbone(model)
        optimizer = optim.Adam(model.fc.parameters(), lr=0.001)
    else:
        phase = "full_finetune"
        unfreeze_all(model)
        optimizer = optim.Adam(model.parameters(), lr=0.0001)

    optimizer.load_state_dict(checkpoint["optimizer_state_dict"])

    return {
        "start_epoch": start_epoch,
        "best_val_acc": best_val_acc,
        "phase": phase,
        "optimizer": optimizer
    }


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

    model = build_model(device)
    criterion = nn.CrossEntropyLoss()

    warmup_epochs = 5
    finetune_epochs = 15
    total_epochs = warmup_epochs + finetune_epochs

    create_csv_log_if_needed()

    print("\nStarting ResNet50 training...")
    print(f"Warm-up epochs: {warmup_epochs}")
    print(f"Fine-tuning epochs: {finetune_epochs}")
    print(f"Total epochs: {total_epochs}")
    print(f"Drive checkpoint folder: {DRIVE_CHECKPOINTS_DIR}")

    resume_state = load_resume_checkpoint_if_exists(model, device, warmup_epochs)

    if resume_state is not None:
        start_epoch = resume_state["start_epoch"]
        best_val_acc = resume_state["best_val_acc"]
        optimizer = resume_state["optimizer"]
    else:
        start_epoch = 1
        best_val_acc = 0.0
        freeze_backbone(model)
        optimizer = optim.Adam(model.fc.parameters(), lr=0.001)

    total_start_time = time.time()

    for epoch_number in range(start_epoch, total_epochs + 1):
        epoch_start_time = time.time()

        if epoch_number <= warmup_epochs:
            phase = "classifier_warmup"

            # Ensure correct optimizer if crossing into a fresh run
            if not any(param.requires_grad for param in model.fc.parameters()):
                freeze_backbone(model)
                optimizer = optim.Adam(model.fc.parameters(), lr=0.001)
        else:
            phase = "full_finetune"

            # Switch optimizer exactly once when entering fine-tuning
            if epoch_number == warmup_epochs + 1:
                unfreeze_all(model)
                optimizer = optim.Adam(model.parameters(), lr=0.0001)

        print(f"\n{'=' * 60}")
        print(f"Epoch {epoch_number}/{total_epochs} - Phase: {phase}")
        print(f"{'=' * 60}")

        train_loss, train_acc = train_epoch(
            model=model,
            loader=train_loader,
            criterion=criterion,
            optimizer=optimizer,
            device=device
        )

        val_loss, val_acc = evaluate(
            model=model,
            loader=test_loader,
            criterion=criterion,
            device=device
        )

        epoch_time = time.time() - epoch_start_time
        lr = optimizer.param_groups[0]["lr"]

        append_csv_log(
            epoch=epoch_number,
            phase=phase,
            train_loss=train_loss,
            train_acc=train_acc,
            val_loss=val_loss,
            val_acc=val_acc,
            epoch_time=epoch_time,
            lr=lr
        )

        save_resume_checkpoint(
            epoch=epoch_number,
            best_val_acc=best_val_acc,
            phase=phase,
            model=model,
            optimizer=optimizer,
        )

        if val_acc > best_val_acc:
            best_val_acc = val_acc
            torch.save(model.state_dict(), BEST_CHECKPOINT_PATH)
            print("New best model saved.")

            # Update resume checkpoint with latest best accuracy too
            save_resume_checkpoint(
                epoch=epoch_number,
                best_val_acc=best_val_acc,
                phase=phase,
                model=model,
                optimizer=optimizer,
            )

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
    print(f"Resume checkpoint saved to: {RESUME_CHECKPOINT_PATH}")
    print(f"CSV log saved to: {CSV_LOG_PATH}")
    print(f"Best validation accuracy achieved: {best_val_acc:.4f}")


if __name__ == "__main__":
    main()