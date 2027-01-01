"""Bake the private Atum 32 cast into optional Veil close-up packs.

    build.py              all 99 performers
    build.py --squad      only Owens, Pike, Dolan and Vega
    build.py --rebuild    bake again, with either
    --from DIR            install packs that were baked before, nothing is downloaded

VEIL_CAST_WORK names a folder for the downloads and the temporary studio, for a
Mac whose own disk is short. ATUM_SOURCE names a checkout that is already there.
"""
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import urllib.request
from zipfile import ZipFile, ZipInfo

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
PIN = 'a15490a649915a899644043464cea5a6bdea7335'
BASE = ['01-Programs-00', '07-Studio-00', '08-Rig-00', '09-Motion-00',
        '11-Body-Data-00', '11-Body-Form-00', '12-Facial-Detail-00', '12-Facial-Form-00',
        '14-Dermis25-00', '14-Takes25-00']
VOLUMES = BASE + ['V26', 'V27', 'V28', 'V29', 'V30', 'V31', 'V32']

# Owens, Pike, Dolan, Vega: people/v32/cast.gd, SQUAD.
SQUAD = ('p011', 'p045', 'p013', 'lucia')


def check(ok, message):
    if not ok:
        raise RuntimeError(message)


def sha(contents):
    return hashlib.sha256(contents).hexdigest()


def restore(source, app):
    """Use the original studio scene, current identity data and final solver scripts."""
    db = json.loads((source / 'Volumes.json').read_text())
    app.mkdir(exist_ok=True)
    expected = db['expected']
    for volume in VOLUMES:
        path = source / 'Volumes' / (volume + '.zip')
        pointer = subprocess.check_output(['git', 'show', PIN + ':Volumes/' + path.name], cwd=source)
        check(('oid sha256:' + sha(path.read_bytes())).encode() in pointer, str(path))
        with ZipFile(path) as archive:
            for name in archive.namelist():
                prefix = 'v25/app/' if volume in BASE else 'Changes/'
                if not name.startswith(prefix) or name.endswith('/'):
                    continue
                item = name[len(prefix):]
                out = app / item
                check(out.resolve().is_relative_to(app.resolve()), name)
                if volume not in BASE and not (out.exists() or item.startswith(
                        ('face25/', 'dermis25/', 'hair25/', 'body25/', 'addons/atum_motion/'))
                        or item.endswith(('-run.dyn', '.gd', '.gdshader', '.gdshaderinc', '.json'))):
                    continue
                data = archive.read(name)
                if volume not in BASE and (item == 'project.godot' or sha(data) != expected.get(item)):
                    continue
                out.parent.mkdir(parents=True, exist_ok=True)
                out.write_bytes(data)
    people = json.loads((app / 'people25.json').read_text())
    records = {}
    groups = json.loads((source / 'Cast/pipeline/batches.json').read_text())
    for batch, keys in groups.items():
        receipt = json.loads((source / 'Cast/tests/batches' / (batch + '.json')).read_text())
        check(keys == receipt['ids'] and len(keys) == 5, batch)
        for row in receipt['actors']:
            key = row['key']
            check(key in keys and key not in records and row['ticks'] == 1201 and len(row['takes']) == 7, key)
            spec = people[key]
            records[key] = dict(id=spec['id'], sex=spec['sex'][0], master=row['source'] or key,
                                batch=batch, groom=row['groom'])
    check({v['id'] for v in records.values()} == set(range(1, 101)), 'incomplete roster')
    for name, digest in expected.items():
        if name in ('people25.json', 'cranial.gd', 'sculpt.gd') or name.endswith('-run.dyn') or (
                name.startswith(('body25/', 'face25/', 'dermis25/')) and (app / name).is_file()):
            check(sha((app / name).read_bytes()) == digest, name)
    return records


def package(baked, dest, roster, only=()):
    dest.mkdir(exist_ok=True, parents=True)
    packs = {}
    for key, spec in roster.items():
        if key == 'lead' or only and key not in only:
            continue
        master = spec['master'] or key
        run = ROOT / 'people/v32/lead_run.res' if master == 'lead' else baked / f'{master}_run.res'
        tmp = dest / (key + '.tmp')
        with ZipFile(tmp, 'w') as archive:
            for name, src in [('body', baked / (key + '_body.res')), ('face', baked / (key + '_face.res')), ('run', run)]:
                archive.writestr(ZipInfo(name + '.res'), src.read_bytes())
        digest = sha(tmp.read_bytes())
        size = tmp.stat().st_size
        check(size <= 10 * 1024**2, key)
        packs[key] = dict(spec, bytes=size, sha256=digest)
        tmp.replace(dest / (key + '-' + digest[:12] + '.zip'))
    index = dest / 'index.json'
    if only and index.is_file():
        packs = {**json.loads(index.read_text()), **packs}
    index.write_text(json.dumps(packs, sort_keys=True))
    print(len(packs), 'actors in', sum(p['bytes'] for p in packs.values()), 'bytes', flush=True)
    return index


def bake(app, roster, temp, godot, workers=2, only=()):
    from concurrent.futures import ThreadPoolExecutor
    baked = temp / 'full'
    baked.mkdir(exist_ok=True)
    plan = temp / 'verified.json'
    plan.write_text(json.dumps(roster))
    fitter = temp / 'fit.gd'
    shutil.copyfile(HERE / 'fit.gd.in', fitter)

    def group(batch):
        keys = list(only) or [k for k, info in roster.items() if info['batch'] == batch and k != 'lead']
        log = temp / ('fit-' + batch + '.log')
        args = [godot, '--headless', '--path', app, '--script', fitter, '--', ROOT, baked, plan, *keys]
        with log.open('w') as stream:
            result = subprocess.run(args, stdout=stream, stderr=subprocess.STDOUT, timeout=3600)
        # The studio's own muscle solver is built for Linux alone, and the fit does without it.
        text = '\n'.join(line for line in log.read_text().splitlines() if 'motor.gdextension' not in line)
        check(result.returncode == 0 and 'ERROR:' not in text and text.count('Cast ') == len(keys),
              f'Fit failed in {log}\n{text[:800]}')
        print('Fitted', batch, *keys, flush=True)

    subprocess.run([godot, '--headless', '--path', ROOT, '--script', HERE / 'runs.gd',
                    '--', app, baked], check=True)
    groups = ['squad'] if only else sorted({spec['batch'] for spec in roster.values()})
    with ThreadPoolExecutor(max_workers=workers) as pool:
        for start in range(0, len(groups), workers):
            list(pool.map(group, groups[start:start+workers]))
    return baked


def fetch(source):
    """The LFS volumes, asked for over plain HTTPS: `git lfs` need not be installed."""
    wanted = {}
    for volume in VOLUMES:
        path = source / 'Volumes' / (volume + '.zip')
        pointer = subprocess.check_output(['git', 'show', PIN + ':Volumes/' + path.name], cwd=source).decode().split()
        row = dict(oid=pointer[pointer.index('oid') + 1][7:], size=int(pointer[pointer.index('size') + 1]))
        if path.is_file() and path.stat().st_size == row['size'] and sha(path.read_bytes()) == row['oid']:
            continue
        wanted[row['oid']] = (path, row)
    if not wanted:
        return
    host = 'protocol=https\nhost=github.com\npath=anka-ventures-labs/atum-world-assets.git\n\n'
    login = dict(line.split('=', 1) for line in subprocess.run(
        ['git', 'credential', 'fill'], input=host, capture_output=True, text=True, check=True).stdout.splitlines() if '=' in line)
    from base64 import b64encode
    basic = b64encode((login['username'] + ':' + login['password']).encode()).decode()
    kind = 'application/vnd.git-lfs+json'
    ask = urllib.request.Request(
        'https://github.com/anka-ventures-labs/atum-world-assets.git/info/lfs/objects/batch',
        json.dumps(dict(operation='download', transfers=['basic'], objects=[row for _, row in wanted.values()])).encode(),
        {'Accept': kind, 'Content-Type': kind, 'Authorization': 'Basic ' + basic})
    for item in json.load(urllib.request.urlopen(ask, timeout=60))['objects']:
        path, row = wanted[item['oid']]
        link = item['actions']['download']
        print('Downloading', path.name, row['size'] >> 20, 'MB', flush=True)
        part = path.with_suffix('.part')
        with urllib.request.urlopen(urllib.request.Request(link['href'], headers=link.get('header', {})), timeout=60) as src, part.open('wb') as out:
            shutil.copyfileobj(src, out, 1 << 20)
        check(sha(part.read_bytes()) == item['oid'], path.name)
        part.replace(path)


def checkout(temp):
    if 'ATUM_SOURCE' in os.environ:
        source = Path(os.environ['ATUM_SOURCE']).expanduser().resolve()
    else:
        source = temp / 'assets'
        git = ['git', '-C', source]
        subprocess.run(['git', 'clone', '--no-checkout', '--depth=1', '--single-branch',
                        '--branch', 'studio/restore-v32',
                        'https://github.com/anka-ventures-labs/atum-world-assets.git', source], check=True)
        if subprocess.check_output(git + ['rev-parse', 'HEAD']).decode().strip() != PIN:
            subprocess.run(git + ['fetch', '--depth=1', 'origin', PIN], check=True)
            subprocess.run(git + ['checkout', '--detach', PIN],
                           env=dict(os.environ, GIT_LFS_SKIP_SMUDGE='1'), check=True)
        subprocess.run(git + ['checkout', 'HEAD', '--', 'Cast', 'Volumes.json', 'Volumes'],
                       env=dict(os.environ, GIT_LFS_SKIP_SMUDGE='1'), check=True)
        fetch(source)
    check(subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=source).decode().strip() == PIN,
          'Expected Atum World checkout ' + PIN)
    return source


def holds(dest, only=()):
    """Whether the index there has everybody who is asked for."""
    index = dest / 'index.json'
    if not index.is_file():
        return False
    rows = json.loads(index.read_text())
    return set(only) <= set(rows) if only else len(rows) == 99


def verify(dest, only=()):
    index = dest / 'index.json'
    rows = json.loads(index.read_text())
    if only:
        rows = {key: rows[key] for key in only}
    count = len(only) or 99
    check(len(rows) == count and len({s['id'] for s in rows.values()}) == count, 'Incomplete cast')
    paths = []
    for key, spec in rows.items():
        digest = spec['sha256']
        check(key.isascii() and key.isalnum() and len(digest) == 64 and
              all(c in '0123456789abcdef' for c in digest), key)
        path = dest / (key + '-' + digest[:12] + '.zip')
        check(path.stat().st_size == spec['bytes'] and sha(path.read_bytes()) == digest, str(path))
        paths.append(path)
    return paths


def main():
    dest = Path(os.environ.get('VEIL_CAST_DIR', ROOT / 'build/cast32/packs')).resolve()
    index = dest / 'index.json'
    installed = ROOT / 'people/v32/installed.json'
    if sys.argv[1:2] == ['--stage']:
        target = Path(sys.argv[2]) / 'cast'
        target.mkdir(parents=True, exist_ok=True)
        # Everybody, or the four of the squad where only they were made.
        for path in verify(dest, () if holds(dest) else SQUAD):
            out = target / path.name
            if out.is_file() and sha(out.read_bytes()) == sha(path.read_bytes()):
                continue
            shutil.copyfile(path, out.with_suffix('.tmp'))
            out.with_suffix('.tmp').replace(out)
        return
    only = SQUAD if '--squad' in sys.argv else ()
    if '--from' in sys.argv:
        made = Path(sys.argv[sys.argv.index('--from') + 1]).expanduser().resolve()
        paths = verify(made, only)
        rows = json.loads((made / 'index.json').read_text())
        dest.mkdir(parents=True, exist_ok=True)
        if made != dest:
            for path in paths:
                shutil.copyfile(path, dest / path.name)
            if only:
                # Beside whoever is there already.
                known = json.loads(index.read_text()) if index.is_file() else {}
                rows = {**known, **{key: rows[key] for key in only}}
            index.write_text(json.dumps(rows, sort_keys=True))
    elif not holds(dest, only) or '--rebuild' in sys.argv:
        mac = '/Applications/Godot 4.7.2.app/Contents/MacOS/Godot'
        godot = os.environ.get('GODOT') or (mac if Path(mac).exists() else shutil.which('godot'))
        check(godot and subprocess.check_output([godot, '--version']).startswith(b'4.7.2.'),
              'Set GODOT to the Godot 4.7.2 executable')
        with tempfile.TemporaryDirectory(prefix='veil-cast-', dir=os.environ.get('VEIL_CAST_WORK') or None) as folder:
            temp = Path(folder)
            app = temp / 'studio'
            print('Restoring the pinned Atum World volumes...', flush=True)
            roster = restore(checkout(temp), app)
            print('Importing the studio and preparing the run cycles...', flush=True)
            with (temp / 'import.log').open('w') as log:
                subprocess.run([godot, '--headless', '--path', app, '--import'],
                               stdout=log, stderr=subprocess.STDOUT, check=True)
            package(bake(app, roster, temp, godot, only=only), dest, roster, only)
    verify(dest, only)
    # The game puts on whoever is in this list, so the squad's holds only the squad.
    rows = json.loads(index.read_text())
    installed.with_suffix('.tmp').write_text(json.dumps({key: rows[key] for key in (only or rows)}, sort_keys=True))
    installed.with_suffix('.tmp').replace(installed)
    print('Verified the four of the squad: Owens, Pike, Dolan, Vega.' if only else
          'Verified all 99 optional performers.', 'Eli is included in Veil.', flush=True)


if __name__ == '__main__':
    main()
