"""Build every program here with sjasmplus (1.24.0 or later, on the PATH or named by the SJASMPLUS environment variable).

  python build.py   ->  run/: a tape of each program (.tap)

The sound of each tape (.wav, for a real Spectrum's EAR socket) is made from the .tap by tape2wav, from fuse-utils.
"""

import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE / "run"
SJASMPLUS = os.environ.get("SJASMPLUS", "sjasmplus")

# (folder, source, defines): each assembly writes its own tapes, named in the source
PROGRAMS = [
    ("paging", "paging.asm", {}),  # paging-banks.tap, paging-screens.tap
    ("ball", "ball.asm", {}),  # ball-beep.tap
    ("ball", "ball.asm", {"AY": 1}),  # ball-ay.tap
]


def assemble(folder: str, src: str, defines: dict) -> list[str]:
    with tempfile.TemporaryDirectory() as work:
        args = [SJASMPLUS, "--nologo", str(HERE / folder / src)] + [f"-D{k}={v}" for k, v in defines.items()]
        r = subprocess.run(args, cwd=work, capture_output=True, text=True)
        if r.returncode:
            sys.exit(f"{src}: sjasmplus failed\n{r.stdout}\n{r.stderr}")
        made = []
        for tap in sorted(Path(work).glob("*.tap")):
            shutil.copyfile(tap, OUT / tap.name)
            made.append(tap.name)
        return made


def main() -> None:
    OUT.mkdir(exist_ok=True)
    for folder, src, defines in PROGRAMS:
        for name in assemble(folder, src, defines):
            print(f"run/{name}")


if __name__ == "__main__":
    main()
