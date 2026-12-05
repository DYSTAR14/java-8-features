#!/usr/bin/env bash
# Proves that the examples in docs/CHEATSHEET.md really give the results printed there.
#
#   Cheat8.java   : all Java 8 examples. Compiled TWICE: with --release 8 (so no newer API can hide in it)
#                   and with --release 21 (using the real Employee record). Both must pass.
#   Cheat21.java  : the Java 9 to 21 examples, compiled with --release 21.
#   must_fail     : lines the sheet says do NOT compile. Each one must fail, with the error the sheet shows.
#                   (The expected text is javac's English message.)
#
# Needs JDK 21 or newer.   Run:  ./tools/check-cheatsheet.sh
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
HERE="$ROOT/tools/cheatsheet-check"
OUT="$(mktemp -d)"; trap 'rm -rf "$OUT"' EXIT
fail=0

echo "== Java 8 examples, --release 8 (Employee = plain class with record-style methods) =="
javac --release 8 -Xlint:-options -encoding UTF-8 -sourcepath "$HERE/java8-support:$ROOT/lessons-java8/common" -d "$OUT/a" "$HERE/Cheat8.java" && java -cp "$OUT/a" Cheat8 || fail=1

echo "== Same Java 8 examples, --release 21 (Employee = real record) =="
javac --release 21 -encoding UTF-8 -sourcepath "$ROOT/lessons/common" -d "$OUT/b" "$HERE/Cheat8.java" && java -cp "$OUT/b" Cheat8 || fail=1

echo "== Java 9 to 21 examples, --release 21 =="
javac --release 21 -encoding UTF-8 -sourcepath "$ROOT/lessons/common" -d "$OUT/c" "$HERE/Cheat21.java" && java -cp "$OUT/c" Cheat21 || fail=1

echo "== Lines the sheet says do NOT compile, --release 8 =="
k=0; nok=0; nbad=0
must_fail() {   # must_fail "<part of the expected javac error>" "<one Java statement; 'staff' is a List<Employee>>"
  k=$((k + 1))
  local d="$OUT/neg/$k"; mkdir -p "$d"
  printf 'import java.util.*;\nimport java.util.stream.*;\nclass Neg%s { void m(List<Employee> staff) { %s } }\n' "$k" "$2" > "$d/Neg$k.java"
  if javac --release 8 -Xlint:-options -encoding UTF-8 -sourcepath "$HERE/java8-support" -d "$d" "$d/Neg$k.java" > "$d/log" 2>&1; then
    nbad=$((nbad + 1)); echo "MISMATCH: it compiled, but the sheet says it does not: $2"
  elif grep -qF -- "$1" "$d/log"; then
    nok=$((nok + 1))
  else
    nbad=$((nbad + 1)); echo "MISMATCH: it failed, but not with \"$1\": $2"; head -3 "$d/log"
  fi
}
# section 9 (and trap "int n = stream.count()" in section 19)
must_fail 'possible lossy conversion from long to int'           'int n = staff.stream().count();'
must_fail 'Optional<Double> cannot be converted to Double'       'Double d = staff.stream().map(Employee::salary).findFirst();'
must_fail 'Stream<Employee> cannot be converted to List<Employee>' 'List<Employee> l = staff.stream().filter(e -> e.age() > 30);'
must_fail 'incompatible equality constraints Integer,Long'       'Map<String, Integer> m = staff.stream().collect(Collectors.groupingBy(Employee::department, Collectors.counting()));'
must_fail 'incompatible equality constraints Employee,Optional'  'Map<String, Employee> m = staff.stream().collect(Collectors.groupingBy(Employee::department, Collectors.maxBy(Comparator.comparingDouble(Employee::salary))));'
# section 0 item 12, section 11 and section 19: comparing(lambda).reversed()
must_fail 'cannot find symbol'                                   'staff.stream().sorted(Comparator.comparing(e -> e.salary()).reversed());'
# section 19: checked exception in a lambda
must_fail 'unreported exception'                                 'staff.stream().map(e -> { Thread.sleep(1); return e; }).count();'
echo "Must-not-compile: $nok passed, $nbad failed"
[ $nbad -eq 0 ] || fail=1

[ $fail -eq 0 ] && echo "ALL CHEAT SHEET EXAMPLES VERIFIED" || { echo "SOMETHING FAILED"; exit 1; }
