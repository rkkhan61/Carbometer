from pathlib import Path
from PIL import Image
from torch.utils.data import Dataset
import torchvision.transforms as transforms

from .config import IMAGES_DIR, TRAIN_SPLIT, TEST_SPLIT


IMAGENET_MEAN = [0.485, 0.456, 0.406]
IMAGENET_STD = [0.229, 0.224, 0.225]


class Food101Dataset(Dataset):
    """
    Custom PyTorch Dataset loader for Food-101.
    Uses the official train/test split files.
    """

    def __init__(self, split_file, transform=None):
        self.transform = transform
        self.samples = []

        with open(split_file, "r") as f:
            lines = f.read().splitlines()

        for line in lines:
            class_name, image_id = line.split("/")
            image_path = IMAGES_DIR / class_name / f"{image_id}.jpg"
            self.samples.append((image_path, class_name))

        self.classes = sorted(list({class_name for _, class_name in self.samples}))
        self.class_to_idx = {cls: idx for idx, cls in enumerate(self.classes)}

    def __len__(self):
        return len(self.samples)

    def __getitem__(self, index):
        image_path, class_name = self.samples[index]

        image = Image.open(image_path).convert("RGB")

        if self.transform:
            image = self.transform(image)

        label = self.class_to_idx[class_name]
        return image, label


def get_transforms():
    train_transform = transforms.Compose([
        transforms.Resize((256, 256)),
        transforms.RandomResizedCrop(224),
        transforms.RandomHorizontalFlip(),
        transforms.ToTensor(),
        transforms.Normalize(mean=IMAGENET_MEAN, std=IMAGENET_STD),
    ])

    test_transform = transforms.Compose([
        transforms.Resize((224, 224)),
        transforms.ToTensor(),
        transforms.Normalize(mean=IMAGENET_MEAN, std=IMAGENET_STD),
    ])

    return train_transform, test_transform


def get_datasets():
    train_transform, test_transform = get_transforms()

    train_dataset = Food101Dataset(
        split_file=TRAIN_SPLIT,
        transform=train_transform
    )

    test_dataset = Food101Dataset(
        split_file=TEST_SPLIT,
        transform=test_transform
    )

    return train_dataset, test_dataset