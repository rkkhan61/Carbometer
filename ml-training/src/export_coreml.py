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

MOBILENET_OUTPUT = COREML_DIR / "MobileNetV2Food101.mlmodel"
RESNET50_OUTPUT = COREML_DIR / "ResNet50Food101.mlmodel"


IMAGENET_MEAN = [0.485, 0.456, 0.406]
IMAGENET_STD = [0.229, 0.224, 0.225]

COREML_BIAS = [
    -IMAGENET_MEAN[0] / IMAGENET_STD[0],
    -IMAGENET_MEAN[1] / IMAGENET_STD[1],
    -IMAGENET_MEAN[2] / IMAGENET_STD[2],
]

COREML_SCALE = 1.0 / (255.0 * IMAGENET_STD[0])


def verify_checkpoint_exists(path: Path):
    if not path.exists():
        raise FileNotFoundError(f"Missing checkpoint: {path}")
    print(f"Found checkpoint: {path}")


def get_class_labels():
    print("Loading Food-101 class labels...")
    train_dataset, _ = get_datasets()
    class_labels = train_dataset.classes
    print(f"Loaded {len(class_labels)} class labels.")
    return class_labels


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

    if isinstance(state_dict, dict) and "model_state_dict" in state_dict:
        state_dict = state_dict["model_state_dict"]

    model.load_state_dict(state_dict)
    model.eval()
    print(f"{model_name} checkpoint loaded successfully.")
    return model


class WrappedClassifier(nn.Module):
    def __init__(self, base_model: nn.Module):
        super().__init__()
        self.base_model = base_model
        self.softmax = nn.Softmax(dim=1)

    def forward(self, x):
        logits = self.base_model(x)
        probs = self.softmax(logits)
        return probs


def convert_model_to_coreml(
    model: torch.nn.Module,
    output_path: Path,
    model_name: str,
    class_labels: list[str]
):
    print(f"\nTracing {model_name} with dummy input...")
    dummy_input = torch.randn(1, 3, 224, 224)

    wrapped_model = WrappedClassifier(model)
    wrapped_model.eval()

    traced_model = torch.jit.trace(wrapped_model, dummy_input)
    traced_model.eval()

    print(f"Converting {model_name} to CoreML...")

    mlmodel = ct.convert(
        traced_model,
        inputs=[
            ct.ImageType(
                name="input_1",
                shape=dummy_input.shape,
                scale=COREML_SCALE,
                bias=COREML_BIAS
            )
        ],
        classifier_config=ct.ClassifierConfig(class_labels),
        convert_to="neuralnetwork"
    )

    mlmodel.author = "Raid Khan"
    mlmodel.short_description = f"{model_name} classifier trained on Food-101"
    mlmodel.version = "1.0"
    mlmodel.input_description["input_1"] = "Input food image"
    predicted_feature_name = mlmodel.get_spec().description.predictedFeatureName
    predicted_probabilities_name = mlmodel.get_spec().description.predictedProbabilitiesName

    if predicted_feature_name:
        mlmodel.output_description[predicted_feature_name] = "Predicted food label"

    if predicted_probabilities_name:
        mlmodel.output_description[predicted_probabilities_name] = "Class probabilities"

    print(f"Saving {model_name} CoreML model to: {output_path}")
    mlmodel.save(str(output_path))

    print(f"{model_name} CoreML conversion complete.")


def inspect_coreml_model(path: Path, model_name: str):
    print(f"\nInspecting {model_name} CoreML file...")
    mlmodel = ct.models.MLModel(str(path))
    spec = mlmodel.get_spec()
    desc = spec.description

    print(f"predictedFeatureName: {repr(desc.predictedFeatureName)}")
    print(f"predictedProbabilitiesName: {repr(desc.predictedProbabilitiesName)}")
    print(f"Inputs: {[inp.name for inp in desc.input]}")
    print(f"Outputs: {[out.name for out in desc.output]}")


def main():
    print("Preparing models for CoreML conversion...\n")

    verify_checkpoint_exists(MOBILENET_CHECKPOINT)
    verify_checkpoint_exists(RESNET50_CHECKPOINT)

    class_labels = get_class_labels()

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
        "MobileNetV2",
        class_labels
    )

    convert_model_to_coreml(
        resnet50_model,
        RESNET50_OUTPUT,
        "ResNet50",
        class_labels
    )

    inspect_coreml_model(MOBILENET_OUTPUT, "MobileNetV2")
    inspect_coreml_model(RESNET50_OUTPUT, "ResNet50")

    print("\nProcess complete: both models converted to CoreML correctly.")


if __name__ == "__main__":
    main()