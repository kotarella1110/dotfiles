include "settings";

def check($name; $actual; $expected):
  if $actual == $expected then empty
  else "FAIL: \($name)\n  expected \($expected | tojson)\n  actual   \($actual | tojson)"
  end;

(.[] as $c | check($c.name; $c.private | sync($c.applied; $c.live); $c.expected)),
check("merge joins arrays without repeating entries and lets the overlay win";
  merge({a: [1, 2], b: {c: 1, d: 1}}; {a: [2, 3], b: {d: 2}});
  {a: [1, 2, 3], b: {c: 1, d: 2}})
