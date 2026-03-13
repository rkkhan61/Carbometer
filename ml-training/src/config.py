from pathlib import Path

# Update this path if your dataset is moved later
FOOD101_ROOT = Path.home() / "Documents" / "food101"

IMAGES_DIR = FOOD101_ROOT / "images"
META_DIR = FOOD101_ROOT / "meta"
TRAIN_SPLIT = META_DIR / "train.txt"
TEST_SPLIT = META_DIR / "test.txt"