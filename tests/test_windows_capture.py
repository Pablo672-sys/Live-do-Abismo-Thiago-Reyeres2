from __future__ import annotations

import sys
from argparse import Namespace
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts"))
import windows_ffmpeg_capture


def test_capture_targets_only_renderer_window() -> None:
    args = Namespace(
        fps=30,
        width=720,
        height=1280,
        bitrate=2500,
        output_file="",
        rtmp_url="rtmp://127.0.0.1/live/test",
    )
    command = windows_ffmpeg_capture.build_command(args, "ffmpeg", "hwnd=0x1234")
    assert "hwnd=0x1234" in command
    assert "desktop" not in command
    assert "libx264" in command
    assert command[-3:] == ["-f", "flv", "rtmp://127.0.0.1/live/test"]
