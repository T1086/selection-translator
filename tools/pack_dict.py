"""Packs the offline dictionary as the separate download listed in manifest.json.

    python tools/pack_dict.py

Writes dist/ecdict-v1.zip and compares its size and SHA-256 with the manifest entry.
The zip has fixed timestamps, so the same dictionary files give the same digest.
"""
import hashlib
import json
import pathlib
import sys
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / 'dist' / 'ecdict-v1.zip'
FILES = [('dict/ecdict.dat', 'ecdict.dat'), ('dict/ecdict.idx', 'ecdict.idx'), ('LICENSES/ECDICT-MIT.txt', 'ECDICT-MIT.txt')]


def main():
    OUT.parent.mkdir(exist_ok=True)
    with zipfile.ZipFile(OUT, 'w') as z:
        for src, name in FILES:
            info = zipfile.ZipInfo(name, date_time=(1980, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(info, (ROOT / src).read_bytes(), compresslevel=9)

    size, digest = OUT.stat().st_size, hashlib.sha256(OUT.read_bytes()).hexdigest()
    print(f'{OUT}\nsize {size}\nsha256 {digest}')

    manifest = json.loads((ROOT / 'manifest.json').read_text(encoding='utf-8'))
    entry = next((f for d in manifest.get('dictionaries', []) for f in d['files'] if f['name'] == OUT.name), None)
    if not entry or entry['size'] != size or entry['sha256'] != digest:
        sys.exit('manifest.json does not match this file: update its size and sha256')


if __name__ == '__main__':
    main()
