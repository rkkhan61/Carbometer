from pathlib import Path

import torch
import torch.nn as nn
import torchvision.models as models
import coremltools as ct


PROJECT_ROOT = Path(__file__).resolve().parent.parent
CHECKPOINTS_DIR = PROJECT_ROOT / "outputs" / "checkpoints"
COREML_DIR = PROJECT_ROOT / "outputs" / "coreml"

COREML_DIR.mkdir(parents=True, exist_ok=True)

MOBILENET_CHECKPOINT = CHECKPOINTS_DIR / "mobilenetv2_food101_best.pth"
RESNET50_CHECKPOINT = CHECKPOINTS_DIR / "resnet50_food101_best.pth"

MOBILENET_OUTPUT = COREML_DIR / "MobileNetV2Food101.mlpackage"
RESNET50_OUTPUT = COREML_DIR / "ResNet50Food101.mlpackage"


def verify_checkpoint_exists(path: Path):
    if not path.exists():
        raise FileNotFoundError(f"Missing checkpoint: {path}")
    print(f"Found checkpoint: {path}")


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


def load_checkpoint(model: torch.nn.Module, checkpoint_path: Path, model_name: str):
    state_dict = torch.load(checkpoint_path, map_location="cpu")
    model.load_state_dict(state_dict)
    model.eval()
    print(f"{model_name} checkpoint loaded successfully.")
    return model


def convert_model_to_coreml(model: torch.nn.Module, output_path: Path, model_name: str):
    print(f"\nTracing {model_name} with dummy input...")
    dummy_input = torch.randn(1, 3, 224, 224)

    traced_model = torch.jit.trace(model, dummy_input)
    traced_model.eval()

    print(f"Converting {model_name} to CoreML...")
    mlmodel = ct.convert(
        traced_model,
        inputs=[ct.ImageType(name="input_1", shape=dummy_input.shape)],
        convert_to="mlprogram"
    )

    print(f"Saving {model_name} CoreML model to: {output_path}")
    mlmodel.save(str(output_path))

    print(f"{model_name} CoreML conversion complete.")


def main():
    print("Preparing models for CoreML conversion...\n")

    verify_checkpoint_exists(MOBILENET_CHECKPOINT)
    verify_checkpoint_exists(RESNET50_CHECKPOINT)

    print("\nBuilding model architectures...")
    mobilenet_model = build_mobilenetv2()
    resnet50_model = build_resnet50()

    print("\nLoading checkpoints...")
    mobilenet_model = load_checkpoint(
        mobilenet_model,
        MOBILENET_CHECKPOINT,
        "MobileNetV2"
    )
    resnet50_model = load_checkpoint(
        resnet50_model,
        RESNET50_CHECKPOINT,
        "ResNet50"
    )

    print("\nRunning dummy forward pass checks...")
    with torch.no_grad():
        mobilenet_output = mobilenet_model(torch.randn(1, 3, 224, 224))
        resnet50_output = resnet50_model(torch.randn(1, 3, 224, 224))

    print(f"MobileNetV2 dummy output shape: {tuple(mobilenet_output.shape)}")
    print(f"ResNet50 dummy output shape: {tuple(resnet50_output.shape)}")

    convert_model_to_coreml(
        mobilenet_model,
        MOBILENET_OUTPUT,
        "MobileNetV2"
    )

    convert_model_to_coreml(
        resnet50_model,
        RESNET50_OUTPUT,
        "ResNet50"
    )

    print("\nProcess complete: both models converted to CoreML.")


if __name__ == "__main__":
    main()