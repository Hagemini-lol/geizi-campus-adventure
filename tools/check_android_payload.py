from pathlib import Path
import json, os, shutil, subprocess, sys, zipfile

game=Path(__file__).resolve().parents[1]
target=game/'runtime/android_apk_check'/str(os.getpid())
target.mkdir(parents=True)
with zipfile.ZipFile(game/'gei子的冒险.apk') as archive:
    for item in archive.infolist():
        if not item.filename.startswith('assets/') or item.is_dir():continue
        name=Path(item.filename.removeprefix('assets/'))
        assert not name.is_absolute() and '..' not in name.parts
        path=target/name;path.parent.mkdir(parents=True,exist_ok=True)
        path.write_bytes(archive.read(item))
engine=Path(os.getenv('CAMPUS_ENGINE',game.parent/'Godot_v4.7.2-stable_win64_console.exe'))
command=[str(engine),'--headless','--fixed-fps','60','--quit-after','320','--path',str(target),'--script',str(game/'source/tests/pocket_check.gd'),
    '--','--mobile-controls','--manual-story-checks','--save-dir='+str(game/'runtime/mobile_apk_test_saves'),
    '--settings-path='+str(game/'runtime/mobile_apk_test_settings.json')]
env=os.environ.copy()
env['APPDATA']=str(game/'runtime')
result=subprocess.run(command,env=env,capture_output=True,timeout=100)
log=result.stdout+result.stderr
(game/'runtime/android_payload_boot.log').write_bytes(log)
assert result.returncode==0 and b'POCKET_CHECKS 14 []' in log and b'ERROR:' not in log, 'See runtime/android_payload_boot.log'
report=json.loads((game/'runtime/android_package_checks.json').read_text(encoding='utf-8'))
report['exported_resource_payload_tested_with_desktop_engine']=True
report['exported_payload_touch_checks']=14
(game/'runtime/android_package_checks.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8')
print('ANDROID_EXPORTED_PAYLOAD_PASSED')
