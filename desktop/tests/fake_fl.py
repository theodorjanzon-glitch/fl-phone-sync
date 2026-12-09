"""Stands in for FL Studio in tests and writes <project>.wav next to each project it renders.

Windows style:  /R /Ewav C:\\path\\project.flp
macOS style:    -R -Ewav -F/path/folder/        (renders every .flp in the folder)
"""
import pathlib
import subprocess
import sys
import time

import imageio_ffmpeg

args = sys.argv[1:]
folder = next((a[2:] for a in args if a.startswith("-F")), None)
if folder is not None:
    assert "-R" in args and "-Ewav" in args, args
    assert not any(a.startswith("/R") or a.startswith("/E") for a in args), "Mac FL reads /switches as files"
    projects = sorted(pathlib.Path(folder).glob("*.flp"))
else:
    assert "/R" in args and "/Ewav" in args, args
    projects = [pathlib.Path(args[-1])]

time.sleep(1)
for flp in projects:
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-y", "-loglevel", "error", "-f", "lavfi",
                    "-i", "sine=frequency=440:duration=20", "-ac", "2", "-ar", "44100",
                    str(flp.with_suffix(".wav"))], check=True)
