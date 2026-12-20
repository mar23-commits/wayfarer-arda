#!/bin/bash
# Builds every person: the hero, the townsfolk and the brigands. Usage: tools/people/build_townsfolk.sh [blender]
set -e
cd "$(dirname "$0")/../.."
B=${1:-blender}
python3 tools/people/make_townsfolk.py
for s in tools/people/specs/hero.json tools/people/specs/townsfolk_*.json tools/people/specs/brigand_*.json tools/people/specs/barliman.json tools/people/specs/wat.json tools/people/specs/ulbert.json tools/people/specs/nob.json tools/people/specs/strider.json tools/people/specs/ferny.json tools/people/specs/southerner.json tools/people/specs/brannock.json tools/people/specs/nat.json tools/people/specs/harry.json tools/people/specs/ostler.json tools/people/specs/frodo.json tools/people/specs/sam.json tools/people/specs/merry.json tools/people/specs/pippin.json tools/people/specs/gandalf.json tools/people/specs/fenn.json tools/people/specs/wraith.json; do
  n=$(basename "$s" .json)
  "$B" -b --factory-startup --python tools/people/make_person.py -- "$s" "assets/people/$n.glb" > "/tmp/$n.log" 2>&1
  grep -q "^WROTE" "/tmp/$n.log" || { echo "FAILED $n (see /tmp/$n.log)"; exit 1; }
  echo "built $n"
done
