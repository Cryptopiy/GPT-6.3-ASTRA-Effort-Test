set -e
cat tools/mesh.py "tools/$1.py" > ../modeling.py
../venv/bin/python tools/link.py ../modeling.py 2>../mcp.log
