"""Past de kopie in /tmp/b aan voor een test."""
import re, sys
from pathlib import Path
name = sys.argv[1]
p = Path('/tmp/b/source/RemoteDelegate.mc')
s = p.read_text(encoding='utf8')
# Elke aanraking in het log
for f, what in (('onKey', 'event.getKey()'), ('onTap', 'event.getCoordinates()'), ('onHold', 'event.getCoordinates()'), ('onDrag', 'event.getType() + " " + event.getCoordinates()'),
                ('onSwipe', 'event.getDirection()'), ('onKeyPressed', 'event.getKey()')):
    s, n = re.subn(r'(function %s\(event\) \{\n)' % f, r'\1        System.println(System.getTimer() + " %s " + %s);\n' % (f, what), s)
    assert n == 1, f
s = s.replace('    function onBack() {\n', '    function onBack() {\n        System.println(System.getTimer() + " onBack");\n')
if name == 'terug':
    # Alsof het horloge zich niets aantrekt van "zelf afgehandeld"
    s = s.replace('        _view.swipe(event.getDirection());\n        return true;', '        _view.swipe(event.getDirection());\n        return false;')
    b = '            _view.swipe(WatchUi.SWIPE_RIGHT);\n        }\n        return true;'
    assert s.count(b) == 1
    s = s.replace(b, '            _view.swipe(WatchUi.SWIPE_RIGHT);\n            return false;\n        }\n        return true;')
if name == 'doof':
    # Alsof het horloge nooit meldt dat een knop is ingedrukt
    b = '    function onKeyPressed(event) {\n'
    assert s.count(b) == 1 and s.count('Storage.getValue("back")') == 1
    s = s.replace(b, '    function onKeyPressed(event) {\n        if (event != null) { return false; }\n').replace('Storage.getValue("back")', 'Storage.getValue("doof")')
p.write_text(s, encoding='utf8')
if name == 'plaatje':
    import subprocess
    subprocess.run(['convert', '-size', '512x512', 'xc:none', '-fill', 'orange', '-draw', 'circle 256,256 256,10', '-fill', 'white', '-draw', 'rectangle 200,60 312,452', '/tmp/b/resources/drawables/youtube.png'], check=True)

if name == 'druk':
    # Alsof de telefoon maar een bericht tegelijk aankan
    q = Path('/tmp/b/source/HomeLink.mc'); t = q.read_text(encoding='utf8')
    a = '        _asked.add(question);\n'
    assert t.count(a) == 1
    q.write_text(t.replace(a, a + '        if (_asked.size() > 1) {\n            System.println(System.getTimer() + " druk: " + question.path);\n            question.onResponse(Communications.BLE_QUEUE_FULL, null);\n            return;\n        }\n').replace('import Toybox.StringUtil;', 'import Toybox.StringUtil;\nimport Toybox.System;'), encoding='utf8')
if name == 'kort':
    q = Path('/tmp/b/source/RemoteView.mc'); t = q.read_text(encoding='utf8')
    assert t.count('const REMOTE_IDLE = 600000;') == 1
    q.write_text(t.replace('const REMOTE_IDLE = 600000;', 'const REMOTE_IDLE = 12000;'), encoding='utf8')
