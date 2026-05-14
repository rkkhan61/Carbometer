# Carbometer

An iOS calorie and nutrition tracking app with on-device food identification using CoreML.

## Overview

Carbometer is a native iOS application built with SwiftUI that allows users to log daily food intake, track macronutrients, and monitor progress over time. Food items can be identified from photos using one of two bundled CoreML models (MobileNetV2 or ResNet50), looked up via the Open Food Facts public API using a barcode scanner, or entered manually. All data is stored locally on-device with no account required.

## Features

- On-device food image classification (MobileNetV2Food101, ResNet50Food101)
- Barcode scanning via Open Food Facts public API
- Manual food entry and a searchable food library
- Daily calorie and macro tracking with progress visualisations
- Weight logging and water intake tracking
- Data export as JSON or CSV
- Fully offline-capable — no API keys required

## Requirements

- Xcode 15 or later
- iOS 17+ simulator or physical device
- SwiftUI, CoreML (included in iOS SDK)

## How to Run

1. Open `Carbometer.xcodeproj` in Xcode
2. Select an iOS 17+ simulator or connected device
3. Build and run (Cmd+R)

No additional configuration is needed. The app runs without any API keys; Open Food Facts is accessed through its public, unauthenticated API.

## ML Models

Two CoreML models are bundled as Xcode resources:

| Model | File | Size |
|-------|------|------|
| MobileNetV2 (Food-101) | `MobileNetV2Food101.mlmodel` | ~9 MB |
| ResNet50 (Food-101) | `ResNet50Food101.mlmodel` | ~91 MB |

Both models were trained on the Food-101 dataset using PyTorch and exported to CoreML format.

## ML Training

- `ml-training/src/` — PyTorch training and CoreML export scripts
- `ml-training/outputs/logs/` — benchmark and training CSV logs (accuracy, inference time, model size comparisons)

## Project Structure

```
Carbometer/          # Swift source files (Views, ViewModels, Services, Models)
Resources/           # food101.json, nutrition data, recipes
ml-training/src/     # Python training scripts
ml-training/outputs/ # Training logs and exported model packages
```

## Author

Raid Khan — COMP390 Honours Year Project, University of Liverpool (2025–26)
