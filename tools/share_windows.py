"""Collect the Windows story game from a local export without player or editor data."""
import hashlib
import shutil
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT.parent / 'gei子的冒险_3D完整版'
ARCHIVE = OUT.with_suffix('.zip')


def files():
    yield from (ROOT / name for name in (
        'gei子的冒险.exe', 'runtime/engine.exe', 'runtime/campus.pck',
        '素材引用.json', '办公室配置.json', '关系与攻略配置.json', '战斗与刷新配置.json',
        '任务配置.json', '剧情配置.json', '物资与交易配置.json', '开始游戏说明.txt',
        '新增素材与配乐来源.md', 'VERSION'))
    for folder in ['资源', '卡牌战斗']:
        for source in sorted((ROOT / folder).rglob('*')):
            if source.is_file() and source.suffix.lower() not in {
                '.import', '.blend', '.blend1', '.log', '.tmp', '.bak', '.cmd'
            } and not any(p.startswith('.') for p in source.relative_to(ROOT).parts):
                yield source


def digest(path):
    with path.open('rb') as f:
        return hashlib.file_digest(f, 'sha256').digest()


def main():
    build = '--zip' not in sys.argv
    if build:
        OUT.mkdir(exist_ok=False)
    entries = list(files())
    for source in entries:
        target = OUT / source.relative_to(ROOT)
        if build:
            target.parent.mkdir(exist_ok=True, parents=True)
            shutil.copy2(source, target)
        if digest(source) != digest(target):
            raise RuntimeError(target)
    if not build:
        with zipfile.ZipFile(ARCHIVE, 'x', zipfile.ZIP_DEFLATED, compresslevel=3) as out:
            for source in entries:
                relative = source.relative_to(ROOT)
                out.write(OUT / relative, OUT.name + '/' + relative.as_posix())
        with zipfile.ZipFile(ARCHIVE) as archive:
            if len(archive.infolist()) != len(entries) or archive.testzip() is not None:
                raise RuntimeError('Archive verification failed')
        print('Verified archive', ARCHIVE.stat().st_size)
    print('Verified files', len(entries), sum(x.stat().st_size for x in entries))


if __name__ == '__main__':
    main()
