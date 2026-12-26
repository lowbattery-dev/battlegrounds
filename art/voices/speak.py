"""Speaks lines with the Kokoro voice model, without internet, and saves them as plain wav files (24,000 samples a second).

python -I art/voices/speak.py <folder with onnxruntime> <folder with model.onnx, tokenizer.json, voices/> <jobs.json> <out folder> [first]
With "first" it goes before other work on this PC, otherwise after it. Lines already spoken are kept.

A job: {"id": "...", "sounds": "...", "voice": {"bf_emma": 0.6, "af_kore": 0.4}, "speed": 1.0, "manner": 0}
Mixing voices makes a new person. "manner" reads the line as if it were that many sounds longer or shorter, which changes
the melody a little: a way to get another take.
"""
import json, os, sys, time, wave

packages, model, jobs, out = sys.argv[1:5]
sys.path.insert(0, packages)
import numpy as np
import onnxruntime

RATE = 24000
if os.name == "nt":
    import ctypes
    ctypes.windll.kernel32.GetCurrentProcess.restype = ctypes.c_void_p
    ctypes.windll.kernel32.SetPriorityClass(ctypes.c_void_p(ctypes.windll.kernel32.GetCurrentProcess()), 0x8000 if "first" in sys.argv else 0x4000)

letters = json.load(open(os.path.join(model, "tokenizer.json"), encoding="utf-8"))["model"]["vocab"]
options = onnxruntime.SessionOptions()
options.intra_op_num_threads = 4
options.log_severity_level = 3
session = onnxruntime.InferenceSession(os.path.join(model, "model.onnx"), options, providers=["CPUExecutionProvider"])
voices = {}


def voice(name):
    if name not in voices:
        voices[name] = np.fromfile(os.path.join(model, "voices", name + ".bin"), np.float32).reshape(-1, 1, 256)
    return voices[name]


def trimmed(sound):
    """Without the silence at both ends, but with a soft start and end."""
    loud = np.abs(sound) > 0.012
    if not loud.any():
        return sound
    first, last = np.argmax(loud), len(loud) - np.argmax(loud[::-1])
    sound = sound[max(first - 700, 0):min(last + 2000, len(sound))].copy()
    ramp = np.linspace(0, 1, 240)
    sound[:240] *= ramp
    sound[-1200:] *= np.linspace(1, 0, 1200)
    return sound


os.makedirs(out, exist_ok=True)
began, spoken = time.time(), 0.0
for job in json.load(open(jobs, encoding="utf-8")):
    if os.path.exists(os.path.join(out, job["id"] + ".wav")):
        continue
    unknown = {c for c in job["sounds"] if c not in letters}
    if unknown:
        print("no letter for", unknown, "in", job["id"])
    tokens = [letters[c] for c in job["sounds"] if c in letters]
    total = sum(job["voice"].values())
    row = int(np.clip(len(tokens) - 1 + job.get("manner", 0), 0, 509))
    style = sum(voice(name)[row] * (share / total) for name, share in job["voice"].items()).astype(np.float32)
    sound = session.run(None, {"input_ids": np.array([[0] + tokens + [0]], np.int64), "style": style.reshape(1, 256),
                               "speed": np.array([job.get("speed", 1.0)], np.float32)})[0].reshape(-1)
    sound = trimmed(sound)
    spoken += len(sound) / RATE
    with wave.open(os.path.join(out, job["id"] + ".wav"), "wb") as f:
        f.setnchannels(1), f.setsampwidth(2), f.setframerate(RATE)
        f.writeframes((np.clip(sound, -1, 1) * 32767).astype("<i2").tobytes())
print("%.0f s of speech in %.0f s" % (spoken, time.time() - began))
