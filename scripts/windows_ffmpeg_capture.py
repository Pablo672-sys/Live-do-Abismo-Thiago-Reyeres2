from __future__ import annotations

import argparse
import signal
import subprocess
import sys
import time
from pathlib import Path



def find_renderer_window() -> str:
    """Return the HWND of the renderer window without capturing the full desktop."""
    import ctypes
    from ctypes import wintypes

    user32 = ctypes.windll.user32
    found: list[int] = []
    enum_callback = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)

    def visit(hwnd: int, _lparam: int) -> bool:
        if not user32.IsWindowVisible(hwnd):
            return True
        length = user32.GetWindowTextLengthW(hwnd)
        if length <= 0:
            return True
        title = ctypes.create_unicode_buffer(length + 1)
        user32.GetWindowTextW(hwnd, title, length + 1)
        if "Boneco Game Renderer" in title.value:
            found.append(int(hwnd))
            return False
        return True

    callback = enum_callback(visit)
    user32.EnumWindows(callback, 0)
    if not found:
        raise RuntimeError("Janela 'Boneco Game Renderer' não encontrada. Abra o renderer e tente novamente.")
    return f"hwnd={hex(found[0])}"

def build_command(args: argparse.Namespace, ffmpeg: str, window_input: str) -> list[str]:
    command = [
        ffmpeg,
        "-hide_banner",
        "-loglevel", "warning",
        "-thread_queue_size", "512",
        "-f", "gdigrab",
        "-framerate", str(args.fps),
        "-draw_mouse", "1",
        "-i", window_input,
        "-thread_queue_size", "512",
        "-f", "f32le",
        "-ar", "48000",
        "-ac", "2",
        "-i", "pipe:0",
        "-vf", f"scale={args.width}:{args.height}:force_original_aspect_ratio=decrease,pad={args.width}:{args.height}:(ow-iw)/2:(oh-ih)/2",
        "-c:v", "libx264",
        "-preset", "veryfast",
        "-tune", "zerolatency",
        "-pix_fmt", "yuv420p",
        "-b:v", f"{args.bitrate}k",
        "-maxrate", f"{args.bitrate}k",
        "-bufsize", f"{args.bitrate * 2}k",
        "-g", str(args.fps * 2),
        "-c:a", "aac",
        "-b:a", "128k",
        "-ar", "48000",
    ]
    if args.output_file:
        target = str(Path(args.output_file).expanduser().resolve())
        Path(target).parent.mkdir(parents=True, exist_ok=True)
        command.extend(["-y", "-movflags", "+faststart", target])
    else:
        command.extend(["-f", "flv", args.rtmp_url])
    return command


def main() -> int:
    parser = argparse.ArgumentParser(description="Captura privada do renderer e áudio WASAPI loopback para FFmpeg/RTMP.")
    parser.add_argument("--rtmp-url", default="")
    parser.add_argument("--output-file", default="")
    parser.add_argument("--width", type=int, default=720)
    parser.add_argument("--height", type=int, default=1280)
    parser.add_argument("--fps", type=int, default=30)
    parser.add_argument("--bitrate", type=int, default=2500)
    args = parser.parse_args()

    if not args.rtmp_url and not args.output_file:
        parser.error("Informe --rtmp-url ou --output-file.")
    ffmpeg = __import__("shutil").which("ffmpeg")
    if not ffmpeg:
        print("FFmpeg não encontrado no PATH.", file=sys.stderr)
        return 2

    try:
        import numpy as np
        import soundcard as sc
    except Exception as exc:
        print(f"Captura de áudio WASAPI indisponível: {type(exc).__name__}: {exc}", file=sys.stderr)
        print("Reinstale as dependências do arquivo requirements-live.txt.", file=sys.stderr)
        return 3

    try:
        speaker = sc.default_speaker()
        if speaker is None:
            raise RuntimeError("Nenhuma saída de áudio padrão foi encontrada.")
        loopback = sc.get_microphone(id=str(speaker.name), include_loopback=True)
        recorder = loopback.recorder(samplerate=48000, channels=2)
    except Exception as exc:
        print(f"Não foi possível abrir o áudio do Windows: {type(exc).__name__}: {exc}", file=sys.stderr)
        return 4

    try:
        window_input = find_renderer_window()
    except Exception as exc:
        print(f"Captura do renderer indisponível: {exc}", file=sys.stderr)
        return 5
    command = build_command(args, ffmpeg, window_input)
    print("Iniciando captura da janela Boneco Game Renderer e áudio do Windows.", flush=True)
    process = subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=None, bufsize=0)
    stop_requested = False

    def request_stop(_signum: int, _frame: object) -> None:
        nonlocal stop_requested
        stop_requested = True

    for sig in (getattr(signal, "SIGINT", None), getattr(signal, "SIGTERM", None)):
        if sig is not None:
            try:
                signal.signal(sig, request_stop)
            except (OSError, ValueError):
                pass

    try:
        with recorder:
            while not stop_requested and process.poll() is None:
                samples = recorder.record(numframes=1024)
                audio = np.asarray(samples, dtype=np.float32)
                if audio.ndim == 1:
                    audio = np.column_stack((audio, audio))
                elif audio.shape[1] == 1:
                    audio = np.repeat(audio, 2, axis=1)
                audio = np.clip(audio[:, :2], -1.0, 1.0).astype("<f4", copy=False)
                try:
                    process.stdin.write(audio.tobytes())
                except (BrokenPipeError, OSError):
                    break
    except KeyboardInterrupt:
        stop_requested = True
    finally:
        if process.stdin:
            try:
                process.stdin.close()
            except OSError:
                pass
        try:
            process.wait(timeout=8)
        except subprocess.TimeoutExpired:
            process.terminate()
            try:
                process.wait(timeout=3)
            except subprocess.TimeoutExpired:
                process.kill()
                process.wait()
    if process.returncode not in (0, None) and not stop_requested:
        print(f"FFmpeg encerrou com código {process.returncode}.", file=sys.stderr)
        return int(process.returncode or 1)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
