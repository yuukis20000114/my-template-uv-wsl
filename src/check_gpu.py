#!/usr/bin/env python3
"""GPU availability checker — WSL2 のネイティブ環境から NVIDIA GPU を確認する。"""

import shutil
import subprocess
import sys
from pathlib import Path


def check_wsl() -> None:
    version = Path("/proc/version")
    if version.exists() and "microsoft" in version.read_text().lower():
        print("Environment: WSL2 (container-less)")
    else:
        print("Environment: native Linux")


def check_nvidia_smi() -> None:
    if shutil.which("nvidia-smi") is None:
        print("nvidia-smi not found — Windows 側の NVIDIA ドライバを確認してください")
        return

    try:
        result = subprocess.run(
            [
                "nvidia-smi",
                "--query-gpu=name,memory.total,driver_version",
                "--format=csv,noheader",
            ],
            capture_output=True,
            text=True,
            check=True,
        )
    except subprocess.CalledProcessError as e:
        print(f"nvidia-smi failed: {e.stderr.strip()}")
        return

    print("GPU detected:")
    for line in result.stdout.strip().splitlines():
        print(f"  {line.strip()}")


def check_torch() -> None:
    try:
        import torch  # noqa: PLC0415
    except ImportError:
        print("torch: 未インストール（このテンプレートは空テンプレートです）")
        return

    print(f"torch: {torch.__version__} (CUDA build: {torch.version.cuda})")
    if torch.cuda.is_available():
        print(f"  cuda.is_available: True / device: {torch.cuda.get_device_name(0)}")
    else:
        print("  cuda.is_available: False")


def main() -> None:
    print(f"Python: {sys.version}")
    check_wsl()
    print()

    check_nvidia_smi()
    print()

    check_torch()
    print()

    print("ML ライブラリの追加例:")
    print("  uv add torch --index https://download.pytorch.org/whl/cu126")
    print("  uv add scikit-learn xgboost lightgbm")
    print("  uv add polars pandas matplotlib")


if __name__ == "__main__":
    main()
