#!/usr/bin/env python3
"""Speaks the lines in *_lines.json. Kokoro gives every character a voice of their own; Chatterbox then acts the line in that voice.
Neither copies a real person. Several takes of each line are made; a transcriber throws out the ones that say something else.
What comes out is dry: build_morgue_audio.py voice puts it in a field, down a telephone or through a wall.
    KOKORO=<folder with kokoro-v1.0.onnx and voices-v1.0.bin> SPOKEN=<folder> speak.py <lines.json> [line ...]"""
import json, os, sys, re, hashlib, warnings; warnings.filterwarnings('ignore')
import numpy as np, soundfile as sf, torch
from difflib import SequenceMatcher
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.environ['SPOKEN']; os.makedirs(OUT, exist_ok=True)
SAMPLE = "Well, I don't know what to tell you. We've lived out here for thirty years, and I have never seen anything like it. Have you? Come on, then. Let's have a look at you."

def main():
    from kokoro_onnx import Kokoro
    from chatterbox.tts import ChatterboxTTS
    from faster_whisper import WhisperModel
    from speechmos import dnsmos
    import librosa, logging; logging.disable(logging.WARNING); torch.set_num_threads(int(os.environ.get('THREADS', 4)))
    J = json.load(open(os.path.join(HERE, sys.argv[1]))); only = sys.argv[2:]; K = None; asr = WhisperModel('base.en', device='cpu', compute_type='int8', cpu_threads=2); m = ChatterboxTTS.from_pretrained(device='cpu')
    key = lambda t: ''.join(c for c in t.lower().replace("'re", ' are').replace("23.10", 'twentythreeten').replace('23 10', 'twentythreeten') if c.isalnum())
    for i, (who, text) in J['lines'].items():
        if only and i not in only: continue
        s = J['speakers'][who]; mark = hashlib.md5(json.dumps([text, {k: v for k, v in s.items() if k != 'room'}]).encode()).hexdigest()[:10]; f = os.path.join(OUT, i + '.wav')
        if os.path.exists(f + '.txt') and open(f + '.txt').read().split()[0] == mark: continue
        ref = os.path.join(OUT, f"_{s['like']}_{s['speed']}.wav")
        if not os.path.exists(ref):
            K = K or Kokoro(os.path.join(os.environ['KOKORO'], 'kokoro-v1.0.onnx'), os.path.join(os.environ['KOKORO'], 'voices-v1.0.bin')); x, r = K.create(SAMPLE, voice=s['like'], speed=s['speed'], lang='en-us' if s['like'][0] == 'a' else 'en-gb'); sf.write(ref, x, r)
        best = None; words = len(text.split())
        for take in range(int(os.environ.get('TAKES', 4))):
            torch.manual_seed(100 + take); w = m.generate(s.get('say', text), audio_prompt_path=ref, exaggeration=s['feel'], cfg_weight=s['hold'], temperature=(.7, .8, .6, .9)[take % 4]).squeeze(0).numpy(); y = librosa.resample(w, orig_sr=m.sr, target_sr=16000)
            on = np.flatnonzero(np.abs(y) > .02 * np.abs(y).max()); y = y[on[0]:on[-1] + 1]; w = w[max(0, int(on[0] / 16000 * m.sr) - 400):int(on[-1] / 16000 * m.sr) + 2400]
            heard = ' '.join(q.text.strip() for q in asr.transcribe(y.astype(np.float32), beam_size=1)[0]); same = SequenceMatcher(None, key(heard), key(text)).ratio(); good = dnsmos.run(np.pad(y / np.abs(y).max() * .9, 200).astype(np.float32), 16000)['p808_mos']; rate = len(y) / 16000 / words
            score = same * 4 + good * .5 - 2 * max(0, rate - .62) - 2 * max(0, .17 - rate)
            if best is None or score > best[0]: best = (score, w, heard, same, good, take)
            if same > .985 and take >= 1: break
        sf.write(f, best[1] / np.abs(best[1]).max() * .9, m.sr); open(f + '.txt', 'w').write(f'{mark} {best[3]:.2f} {best[4]:.2f} {best[2]}'); print(f'{i} said right {best[3]:.2f}, sounds {best[4]:.2f}, take {best[5]}, {len(best[1]) / m.sr:.1f}s: {best[2]}', flush=True)
    print('all spoken', flush=True)
main()
