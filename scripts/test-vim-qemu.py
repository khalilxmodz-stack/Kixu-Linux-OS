#!/usr/bin/env python3
"""Boot the built Kixu ISO, open the real bundled Vim, save a file, and verify it."""

from __future__ import annotations

import fcntl
import os
import pty
import select
import struct
import subprocess
import shutil
import sys
import termios
import time
from pathlib import Path


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: test-vim-qemu.py path/to/kixu.iso", file=sys.stderr)
        return 2

    iso = Path(sys.argv[1]).resolve()
    if not iso.is_file():
        print(f"ERROR: ISO not found: {iso}", file=sys.stderr)
        return 2

    qemu = os.environ.get("QEMU", "qemu-system-x86_64")
    if shutil.which(qemu) is None:
        print(f"ERROR: QEMU executable not found: {qemu}", file=sys.stderr)
        return 2

    master, slave = pty.openpty()
    fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 25, 80, 0, 0))
    env = os.environ.copy()
    env["TERM"] = "linux"

    command = [
        qemu,
        "-machine", "pc",
        "-m", "1024",
        "-cdrom", str(iso),
        "-boot", "d",
        "-display", "none",
        "-serial", "stdio",
        "-monitor", "none",
        "-no-reboot",
    ]
    proc = subprocess.Popen(
        command, stdin=slave, stdout=slave, stderr=slave, close_fds=True, env=env
    )
    os.close(slave)
    transcript = bytearray()

    def read_until(needle: bytes, timeout: float, label: str) -> None:
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            if proc.poll() is not None:
                raise RuntimeError(f"QEMU exited early while waiting for {label} (status {proc.returncode})")
            ready, _, _ = select.select([master], [], [], 0.2)
            if not ready:
                continue
            try:
                chunk = os.read(master, 8192)
            except OSError:
                continue
            if not chunk:
                continue
            transcript.extend(chunk)
            if needle in transcript:
                return
        raise RuntimeError(f"Timed out waiting for {label}")

    def send(data: bytes) -> None:
        os.write(master, data)

    try:
        print("Booting Kixu ISO in QEMU and waiting for Terminal Studio...", flush=True)
        read_until(b"KIXU TERMINAL STUDIO", 150, "Kixu Terminal Studio title")
        read_until(b"Select a workspace tool", 30, "Terminal Studio main menu")
        time.sleep(0.5)

        # Dialog menus are tag-addressable: select tag 1 (Open Vim editor).
        transcript.clear()
        send(b"1\r")
        time.sleep(1.0)
        send(b"i")
        read_until(b"-- INSERT --", 25, "real Vim insert-mode prompt")

        print("Real Vim entered insert mode; writing an integration-test file...", flush=True)
        send(b"KIXU_VIM_QEMU_REAL_OK")
        time.sleep(0.3)
        transcript.clear()
        send(b"\x1b:w! /tmp/kixu-vim-qemu-smoke.txt\r")
        read_until(b"written", 15, "Vim write confirmation")
        transcript.clear()
        send(b":qa!\r")
        read_until(b"Select a workspace tool", 20, "Terminal Studio after Vim exit")

        transcript.clear()
        send(b"14\r")
        read_until(b"Kixu Terminal Studio closed", 15, "normal shell after leaving Studio")

        transcript.clear()
        send(b"cat /tmp/kixu-vim-qemu-smoke.txt; echo KIXU_VIM_QEMU_DONE\r")
        read_until(b"KIXU_VIM_QEMU_REAL_OK", 15, "saved file content")
        read_until(b"KIXU_VIM_QEMU_DONE", 15, "shell completion marker")

        print("PASS: the actual Vim packaged in the ISO opened interactively, accepted input, saved a file, and returned to the shell.", flush=True)
        return 0

    except Exception as exc:
        print(f"ERROR: Vim QEMU integration test failed: {exc}", file=sys.stderr)
        tail = bytes(transcript[-10000:]).decode("utf-8", errors="replace")
        print("--- QEMU serial transcript (tail) ---", file=sys.stderr)
        print(tail, file=sys.stderr)
        return 1
    finally:
        try:
            send(b"poweroff\r")
            time.sleep(0.5)
        except OSError:
            pass
        if proc.poll() is None:
            proc.terminate()
            try:
                proc.wait(timeout=3)
            except subprocess.TimeoutExpired:
                proc.kill()
                proc.wait(timeout=3)
        os.close(master)


if __name__ == "__main__":
    raise SystemExit(main())
