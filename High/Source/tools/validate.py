"""Fail even when the release runtime suppressed a script error."""
from pathlib import Path
import re, sys
data=Path(sys.argv[1]).read_text(encoding="utf-8")
assert "SCRIPT ERROR" not in data and "VERIFIED" in data
cars=re.findall(r"CAR (\d+) (\w+) parts (?:26|27|28) wheels 4 t100 ([.\d]+) vmax ([.\d]+) braking ([.\d]+)",data)
assert len(cars)==10,cars
for _,name,t,v,d in cars:
 assert 1<float(t)<12 and 150<float(v)<400 and 16<float(d)<65,name
assert 'JUMP 0.0' not in data and 'false' in data.split('JUMP ')[1].splitlines()[0]
assert 'COMBINED LAP' in data and '"1600":' in data
assert 'TRAFFIC ' in data and 'GPS ' in data
if len(sys.argv)>2:
 log=Path(sys.argv[2]).read_text()
 assert 'LOOP FINISH 12117' in log and 'resets 0' in log and 'STUCK' not in log
print("PASS")
