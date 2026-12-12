#!/usr/bin/env python3
"""Run a binary unchanged under a memory ceiling, and add --stats-json to zeno's --stats run.

    memwrap.py REAL [ARGS...]

The process becomes REAL (os.execv keeps its PID, so the caller's timeout, wait4 timings and peak
RSS apply to REAL itself). Before the exec, a watchdog is forked; it reads REAL's physical footprint
(macOS proc_pid_rusage, ri_phys_footprint: resident plus compressed memory), first every 5 ms, then
at doubling intervals up to every 0.25 s, and, above
MEMWRAP_GIB gibibytes, writes one line to standard error and kills REAL with SIGKILL. The caller then
sees a non-zero exit and records the instance as failed, with that line as its error. The watchdog
stops when REAL exits (it is then re-parented).

Environment:
  MEMWRAP_GIB        the ceiling in GiB (default 4).
  MEMWRAP_LOG        a file: on REAL's exit the watchdog appends one tab-separated line, the start and
                     end (Unix seconds), the seconds elapsed on the monotonic clock (which, on macOS,
                     does not count system sleep; logs written before 1 Dec 2026 used the Unix clock
                     here, so their durations include sleep), the peak footprint seen in GiB, whether it
                     killed REAL, the binary's name and the -d data file or certificate path.
  MEMWRAP_STATSJSON  a directory. When ARGS contain --stats and no --stats-json and are not
                     `check ...`, append `--stats-json DIR/ID.json`, ID being the stem of the -d data
                     file. zeno's doc/stats-json.md states that the option changes nothing else
                     (standard output, standard error, certificate and verdicts byte-identical;
                     checked by its tests/stats), so pool.py's records are those of the plain run.

Python 3.11 or later, standard library only, macOS only (libproc).
"""

from __future__ import annotations

import ctypes
import ctypes.util
import os
import signal
import sys
import time
from pathlib import Path

RUSAGE_INFO_V2 = 2
FOOTPRINT_OFFSET = 16 + 7 * 8  # ri_uuid[16], then uint64 user, system, idle, interrupt, pageins, wired, resident, footprint


def footprint(libproc: ctypes.CDLL, pid: int) -> int | None:
    buf = ctypes.create_string_buffer(512)
    if libproc.proc_pid_rusage(pid, RUSAGE_INFO_V2, buf) != 0:
        return None
    return int.from_bytes(buf.raw[FOOTPRINT_OFFSET:FOOTPRINT_OFFSET + 8], "little")


def watchdog(pid: int, limit: int, what: str) -> None:
    libproc = ctypes.CDLL(ctypes.util.find_library("proc") or "/usr/lib/libproc.dylib")
    start, t0, peak, killed, pause = time.time(), time.monotonic(), 0, False, 0.005
    while os.getppid() == pid:
        used = footprint(libproc, pid)
        if used is not None:
            peak = max(peak, used)
        if used is not None and used > limit and os.getppid() == pid:
            os.write(2, f"memwrap: killed: physical footprint {used / 2**30:.2f} GiB above the ceiling "
                        f"{limit / 2**30:g} GiB\n".encode())
            try:
                os.kill(pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
            killed = True
            break
        time.sleep(pause)
        pause = min(0.25, pause * 2)  # quick runs end quickly; long runs are polled every 0.25 s
    log = os.environ.get("MEMWRAP_LOG")
    if log:
        end = time.time()
        line = f"{start:.3f}\t{end:.3f}\t{time.monotonic() - t0:.3f}\t{peak / 2**30:.4f}\t{'yes' if killed else 'no'}\t{what}\n"
        fd = os.open(log, os.O_WRONLY | os.O_APPEND | os.O_CREAT, 0o644)
        os.write(fd, line.encode())
        os.close(fd)
    os._exit(0)


def main() -> None:
    if len(sys.argv) < 2:
        print(__doc__, file=sys.stderr)
        sys.exit(2)
    real, args = sys.argv[1], sys.argv[2:]
    statsjson = os.environ.get("MEMWRAP_STATSJSON")
    if statsjson and "--stats" in args and "--stats-json" not in args and args[:1] != ["check"] and "-d" in args:
        stem = Path(args[args.index("-d") + 1]).stem
        Path(statsjson).mkdir(parents=True, exist_ok=True)
        args = [*args, "--stats-json", str(Path(statsjson) / f"{stem}.json")]
    limit = int(float(os.environ.get("MEMWRAP_GIB", "4")) * 2**30)
    target = args[args.index("-d") + 1] if "-d" in args else (args[-1] if args else "")
    what = f"{Path(real).name}{' check' if args[:1] == ['check'] else ''}{' stats' if '--stats' in args else ''}" \
        f"{' certificate' if '--certificate' in args else ''}\t{target}"
    pid = os.getpid()
    if os.fork() == 0:
        for fd in (0, 1):  # the watchdog writes to standard error only; do not hold the caller's pipes
            try:
                os.close(fd)
            except OSError:
                pass
        try:
            os.setsid()
        except OSError:
            pass
        watchdog(pid, limit, what)
    os.execv(real, [real, *args])


if __name__ == "__main__":
    main()
