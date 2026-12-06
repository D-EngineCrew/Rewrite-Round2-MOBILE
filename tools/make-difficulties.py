#!/usr/bin/env python3
"""Genera <chart>-easy.json y <chart>-hard.json a partir de cada chart base de mods/Sonic/data.
Normal = chart original (sin sufijo).
  EASY: quita parte de las notas del JUGADOR (separacion minima ~2.5 steps, sin acordes) y baja la velocidad x0.9.
        Las notas con noteType (mecanicas del mod) y todas las notas del oponente se conservan.
  HARD: mismo chart, velocidad de scroll x1.15.
Uso: python3 tools/make-difficulties.py <carpeta mods/Sonic/data>
"""
import json, glob, os, sys, copy

def thin(song):
    bpm = float(song.get('bpm', 120))
    step = 15000.0 / bpm
    gap = step * 2.5
    kept_total = removed = 0
    last = -1e9
    for sec in song['notes']:
        must = sec.get('mustHitSection', True)
        out = []
        for n in sorted(sec.get('sectionNotes', []), key=lambda x: x[0]):
            data = int(n[1])
            player = (data < 4) if must else (data >= 4)
            special = len(n) > 3 and isinstance(n[3], str) and n[3] != ''
            if not player or special:
                out.append(n)
                continue
            if n[0] - last >= gap:
                out.append(n)
                last = n[0]
            else:
                removed += 1
        sec['sectionNotes'] = out
    return removed

def main(root):
    for f in sorted(glob.glob(os.path.join(root, '*', '*.json'))):
        base = os.path.basename(f)[:-5]
        if base.endswith('-easy') or base.endswith('-hard'):
            continue
        d = json.load(open(f, encoding='utf-8'))
        s = d.get('song', d)
        speed = float(s.get('speed', 1))
        easy = copy.deepcopy(d); es = easy.get('song', easy)
        rem = thin(es); es['speed'] = round(speed * 0.9, 2)
        hard = copy.deepcopy(d); hs = hard.get('song', hard)
        hs['speed'] = round(speed * 1.15, 2)
        d0 = os.path.dirname(f)
        json.dump(easy, open(os.path.join(d0, base + '-easy.json'), 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
        json.dump(hard, open(os.path.join(d0, base + '-hard.json'), 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
        print(base, 'easy: -%d notas, speed %s; hard: speed %s' % (rem, es['speed'], hs['speed']))

main(sys.argv[1])
