import math
from pathlib import Path

import torch
import torch.nn as nn
import torchvision.models as models
import coremltools as ct

from src.datasets import get_datasets


PROJECT_ROOT = Path(__file__).resolve().parent.parent
CHECKPOINTS_DIR = PROJECT_ROOT / "outputs" / "checkpoints"
COREML_DIR = PROJECT_ROOT / "outputs" / "coreml"

COREML_DIR.mkdir(parents=True, exist_ok=True)

MOBILENET_CHECKPOINT = CHECKPOINTS_DIR / "mobilenetv2_food101_best.pth"
RESNET50_CHECKPOINT = CHECKPOINTS_DIR / "resnet50_food101_best.pth"

MOBILENET_OUTPUT = COREML_DIR / "MobileNetV2Food101.mlpackage"
RESNET50_OUTPUT = COREML_DIR / "ResNet50Food101.mlpackage"


def get_class_labels():
    print("Loading Food-101 class labels...")
    train_dataset, _ = get_datasets()
    class_names = train_dataset.classes
    print(f"Loaded {len(class_names)} classes.")
    return class_names


def build_mobilenetv2():
    model = models.mobilenet_v2(weights=None)
    model.classifier[1] = nn.Linear(model.last_channel, 101)
    model.eval()
    return model


def build_resnet50():
    model = models.resnet50(weights=None)
    model.fc = nn.Linear(model.fc.in_features, 101)
    model.eval()
    return model


def load_checkpoint(model, checkpoint_path, name):
    state_dict = torch.load(checkpoint_path, map_location="cpu")
    model.load_state_dict(state_dict)
    model.eval()
    print(f"{name} loaded.")
    return model


def convert(model, output_path, model_name, class_labels):
    print(f"\nConverting {model_name}...")

    dummy_input = torch.randn(1, 3, 224, 224)
    traced_model = torch.jit.trace(model, dummy_input)
    traced_model.eval()

    mlmodel = ct.convert(
        traced_model,
        inputs=[
            ct.ImageType(
                name="input_1",
                shape=dummy_input.shape,
                scale=1.0 / 255.0
            )
        ],
        classifier_config=ct.ClassifierConfig(class_labels),
        convert_to="mlprogram"
    )

    mlmodel.author = "Raid Khan"
    mlmodel.short_description = f"{model_name} food classifier for Food-101"
    mlmodel.input_description["input_1"] = "Input food image"
    if mlmodel.output_description:
        for key in mlmodel.output_description:
            mlmodel.output_description[key] = "Model output"

    mlmodel.save(str(output_path))
    print(f"{model_name} saved to {output_path}")


def main():
    class_labels = get_class_labels()

    mobilenet = build_mobilenetv2()
    resnet = build_resnet50()

    mobilenet = load_checkpoint(mobilenet, MOBILENET_CHECKPOINT, "MobileNetV2")
    resnet = load_checkpoint(resnet, RESNET50_CHECKPOINT, "ResNet50")

    convert(mobilenet, MOBILENET_OUTPUT, "MobileNetV2", class_labels)
    convert(resnet, RESNET50_OUTPUT, "ResNet50", class_labels)

    print("\n Conversion COMPLETE with classifier labels and correct image scaling.")


if __name__ == "__main__":
    main()