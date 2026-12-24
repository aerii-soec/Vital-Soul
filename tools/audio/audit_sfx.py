"""Run with Python 3.10+ from any working directory. No third-party dependencies."""
from array import array
from collections import Counter
from pathlib import Path
import json
import math
import re
import sys
import wave

ROOT = Path(__file__).resolve().parents[2]
CATALOG = (ROOT / "scripts/audio/sfx_catalog.gd").read_text("utf8")
BUS = (ROOT / "default_bus_layout.tres").read_text("utf8")
errors = []


def check(ok, reason):
    if not ok:
        errors.append(reason)


def entries(block):
    rows = re.findall(r'^\s*&"(\w+)": (\[.+\]),$', block, re.M)
    check(len(rows) == len(dict(rows)), "Duplicate catalog key")
    return dict(rows)


def read_pcm(path):
    with wave.open(str(path), "rb") as file:
        check(file.getnchannels() == 1 and file.getsampwidth() == 2, f"{path} needs mono PCM16")
        rate = file.getframerate()
        frames = file.getnframes()
        check(rate in (22050, 44100, 48000), f"{path} bad sample rate")
        data = array("h", file.readframes(frames))
        if sys.byteorder != "little":
            data.byteswap()
    check(len(data) == frames and len(data) >= rate * 0.01, f"{path} truncated or empty")
    return data


def main():
    params, samples = CATALOG.split("const SAMPLES := ")
    config = entries(params)
    paths = entries(samples)
    check(config and config.keys() == paths.keys(), "Missing event or samples")
    sources = set()
    payloads = set()
    counts = Counter()
    peak = gap = dc = 0
    quietest = 0.0
    for event, settings in config.items():
        bus, gain, delay, priority, jitter, limit = json.loads(settings)
        check(f'name = &"{bus}"' in BUS, f"{event} missing bus {bus}")
        check(-60 <= gain <= 0 and delay >= 0 and 1 <= priority <= 5 and 0 <= jitter <= 0.15 and 0 < limit <= 4, event)
        takes = re.findall(r'preload\("res://([^"]+\.wav)"\)', paths.get(event, ""))
        check(takes and len(takes) == len(set(takes)), f"{event} invalid sample list")
        for name in takes:
            counts[bus] += 1
            path = ROOT / name
            sources.add(path)
            check(path.is_relative_to(ROOT / "audio/sfx"), f"{name} is outside the SFX tree")
            try:
                data = read_pcm(path)
                if not data:
                    continue
                raw = data.tobytes()
                check(raw not in payloads, f"{name} duplicate PCM")
                payloads.add(raw)
                offset = abs(sum(data) / len(data))
                level = max(abs(min(data)), max(data))
                rms = math.sqrt(sum(x * x for x in data) / len(data))
                check(offset < 64, f"{name} DC offset")
                check(level < 32767, f"{name} clipping")
                check(rms > 32, f"{name} silent or near-silent")
                peak = max(peak, level)
                dc = max(dc, offset)
                quietest = min(quietest, 20 * math.log10(max(1, rms) / 32768))
                if event in ("heartbeat", "gamble_reel"):
                    seam = abs(data[0] - data[-1])
                    gap = max(gap, seam)
                    check(seam <= 32, f"{name} discontinuous loop boundary")
                sidecar = Path(str(path) + ".import").read_text("utf8")
                check("edit/loop_mode=0" in sidecar, f"{name} unexpected imported loop")
                check(f'source_file="res://{name}"' in sidecar, f"{name} incorrect import path")
            except (OSError, EOFError, wave.Error) as exc:
                errors.append(f"{name} unreadable: {exc}")
    for extra in set((ROOT / "audio/sfx").rglob("*.wav")) - sources:
        errors.append(f"Unregistered WAV {extra}")
    for directory in ("autoload", "scripts"):
        for script in (ROOT / directory).rglob("*.gd"):
            for key in re.findall(r'(?:play_event|play_attack_event|effects\.(?:loop|play|stop))\(&"(\w+)"', script.read_text("utf8")):
                check(key in config, f"{script.name} unknown event {key}")
    print(f"{len(config)} events, {len(sources)} files. Peak {peak}/32768, quietest {quietest:.1f} dBFS RMS, "
          f"max DC {dc:.1f} PCM units, max loop step {gap} PCM units.")
    print(dict(counts))
    if errors:
        raise SystemExit("\n".join(errors))
    print("PASS WAV, imports, bus declarations, event references and duplicate checks")


if __name__ == "__main__":
    main()
