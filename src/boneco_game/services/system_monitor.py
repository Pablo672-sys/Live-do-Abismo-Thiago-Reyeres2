from __future__ import annotations

import platform
import shutil
import subprocess
from pathlib import Path
from typing import Any

from boneco_game.core.settings import PROJECT_DIR

try:
    import psutil
except Exception:  # pragma: no cover - optional fallback
    psutil = None


def _gpu_status() -> dict[str, Any]:
    executable = shutil.which("nvidia-smi")
    if not executable:
        return {"available": False, "name": "", "utilization_percent": None,
                "memory_used_mb": None, "memory_total_mb": None, "temperature_c": None,
                "message": "nvidia-smi não encontrado"}
    query = "name,utilization.gpu,memory.used,memory.total,temperature.gpu"
    try:
        result = subprocess.run(
            [executable, f"--query-gpu={query}", "--format=csv,noheader,nounits"],
            capture_output=True, text=True, timeout=2, check=True,
        )
        fields = [part.strip() for part in result.stdout.splitlines()[0].split(",")]
        if len(fields) != 5:
            raise ValueError("resposta inesperada do nvidia-smi")
        return {
            "available": True, "name": fields[0],
            "utilization_percent": float(fields[1]),
            "memory_used_mb": float(fields[2]), "memory_total_mb": float(fields[3]),
            "temperature_c": float(fields[4]), "message": "",
        }
    except Exception as exc:
        return {"available": False, "name": "", "utilization_percent": None,
                "memory_used_mb": None, "memory_total_mb": None, "temperature_c": None,
                "message": f"GPU indisponível: {type(exc).__name__}"}


def snapshot() -> dict[str, Any]:
    """Return a lightweight cross-platform snapshot; never fails the dashboard."""
    result: dict[str, Any] = {
        "platform": platform.platform(),
        "python": platform.python_version(),
        "cpu_percent": None,
        "cpu_count": psutil.cpu_count(logical=True) if psutil else None,
        "memory_total_mb": None, "memory_used_mb": None, "memory_percent": None,
        "disk_total_gb": None, "disk_used_gb": None, "disk_percent": None,
        "gpu": _gpu_status(),
        "monitor_available": psutil is not None,
    }
    if psutil is not None:
        try:
            result["cpu_percent"] = psutil.cpu_percent(interval=0.12)
            memory = psutil.virtual_memory()
            result.update(memory_total_mb=round(memory.total / 1048576),
                          memory_used_mb=round(memory.used / 1048576),
                          memory_percent=memory.percent)
            disk = psutil.disk_usage(str(Path(PROJECT_DIR).resolve()))
            result.update(disk_total_gb=round(disk.total / 1073741824, 1),
                          disk_used_gb=round(disk.used / 1073741824, 1),
                          disk_percent=disk.percent)
        except Exception as exc:
            result["monitor_error"] = f"{type(exc).__name__}: {exc}"
    else:
        result["monitor_error"] = "Instale psutil para habilitar CPU, RAM e disco."
    return result
