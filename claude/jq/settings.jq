# Unlike jq's `*`, arrays are joined, not replaced, so hooks and autoMode rules from both sides are kept; an entry
# already present is not repeated.
def merge($a; $b):
  if ($a | type) == "object" and ($b | type) == "object" then
    reduce ($b | keys_unsorted[]) as $k ($a; .[$k] = merge($a[$k]; $b[$k]))
  elif ($a | type) == "array" and ($b | type) == "array" then
    reduce ($a + $b)[] as $x ([]; if any(.[]; . == $x) then . else . + [$x] end)
  elif $b == null then $a
  else $b
  end;

# What $new has that $old lacks or holds differently, shaped so that merge() lays it back on.
def added($old; $new):
  if ($old | type) == "object" and ($new | type) == "object" then
    reduce ($new | keys_unsorted[]) as $k ({};
      if ($old | has($k)) then
        added($old[$k]; $new[$k]) as $d | if $d == null then . else .[$k] = $d end
      else .[$k] = $new[$k]
      end)
    | if . == {} then null else . end
  elif ($old | type) == "array" and ($new | type) == "array" then
    [$new[] | select(. as $x | any($old[]; . == $x) | not)] | if . == [] then null else . end
  elif $old == $new then null
  else $new
  end;

# Keys and array entries of $old that $new dropped, as {path} or {path, entry}.
def removed($old; $new; $path):
  if ($old | type) == "object" and ($new | type) == "object" then
    $old | keys_unsorted[] as $k
    | if ($new | has($k)) then removed($old[$k]; $new[$k]; $path + [$k]) else {path: ($path + [$k])} end
  elif ($old | type) == "array" and ($new | type) == "array" then
    $old[] | select(. as $x | any($new[]; . == $x) | not) | {path: $path, entry: .}
  else empty
  end;

def holds($r):
  (try getpath($r.path) catch null) as $v
  | if $r | has("entry") then ($v | type) == "array" and any($v[]; . == $r.entry) else $v != null end;

def drop($r):
  if $r | has("entry") then setpath($r.path; [getpath($r.path)[] | select(. != $r.entry)]) else delpaths([$r.path]) end;

# Keys that run commands, grant permissions or reach the network. Anything that can edit settings.json (an agent, a
# plugin's script) could add these, and once written back they would follow to every Mac without review, so additions
# to them are held for the user to accept.
def held_keys: ["hooks", "permissions", "env", "mcpServers", "apiKeyHelper", "statusLine", "awsAuthRefresh",
  "awsCredentialExport", "otelHeadersHelper"];

# A deny rule only takes permissions away, so it is kept like any other setting.
def split_held:
  (. // {}) as $a
  | ($a.permissions.deny // null) as $deny
  | {kept: ($a | with_entries(select(.key | IN(held_keys[]) | not))
        | if $deny then .permissions.deny = $deny else . end),
     held: ($a | with_entries(select(.key | IN(held_keys[])))
        | if .permissions then .permissions |= del(.deny) | if .permissions == {} then del(.permissions) else . end
          else . end)}
  | map_values(if . == {} then null else . end);

# Carries what changed between the settings.json written on the last switch ($applied) and the one now ($live) into
# the private settings (the input). Removals the private settings cannot undo are declared in the public settings.
def sync($applied; $live):
  [removed($applied; $live; [])] as $removed
  | [$removed[] as $r | select(holds($r) | not) | $r] as $declared
  | (added($applied; $live) | split_held) as $added
  | reduce ($removed[] as $r | select(holds($r)) | $r) as $r (.; drop($r))
  | {private: merge(.; $added.kept), held: $added.held, declared: [$declared[] | .path | join(".")]};
