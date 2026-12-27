"""Make a portable WebGL playtest without the story host or player saves."""
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
root = Path(__file__).resolve().parents[1]
out = root / 'releases/校园3D试玩.zip'
out.parent.mkdir(exist_ok=True)
with ZipFile(out, 'w', ZIP_DEFLATED, compresslevel=6) as z:
    for file in ['启动3D试玩.html','3D试玩说明.md','资源/原项目/assets/ui/covers/游戏封面.png','资源/地图/校园绘卷.png']:
        z.write(root/file,file)
    for folder in ['assets','engine','world','cards','modules']:
        for file in (root/'卡牌战斗'/folder).rglob('*'):
            if not file.is_file() or file.suffix in ['.md','.ps1','.cmd']:continue
            if file.name.startswith(('card-flight','combat-numbers','broken-sword')):continue
            z.write(file,file.relative_to(root))
print(out,out.stat().st_size)