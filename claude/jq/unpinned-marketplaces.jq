# Branches and tags move, so a marketplace is pinned only by a full commit SHA in ref.
# url, file and directory sources cannot be pinned at all.
.extraKnownMarketplaces // {}
| to_entries[]
| select(
    (.value.source.source | IN("github", "git") | not)
    or ((.value.source.ref // "") | test("^[0-9a-f]{40}$") | not)
  )
| .key
