set -euo pipefail
test -x install.sh
bash -n install.sh
luac -p app/hypr.lua
python3 -I -c 'import ast; ast.parse(open("app/scripts/export-todo.py").read())'
/usr/lib/qt6/bin/qmllint app/todo.mjs app/motion.mjs
test/test-sticky-note.mjs
test/test-export-todo
test/test-saving
test/test-click-area
test/test-motion.mjs
test/test-frame-rate
test/test-note
