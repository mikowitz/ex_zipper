---
modules:
  - ExZipper.Zipper.Traversal
---

# ex_zipper.traversal

## Purpose

Runs a function over a depth-first walk that starts at the current focus:
find the first match, find every match, or replace every node.

### ex_zipper.traversal.I1 — find/2 returns the first match from the focus onward
- **scope:** `ExZipper.Zipper.find/2`
- **must:** walk depth-first from the focus, checking the focus first, and return a zipper focused on the first node for which `fun` returns a truthy value (any value but `nil` and `false`); return `nil` when nothing matches before the walk ends, and at the end of a walk; nodes before the focus are never checked
- **kind:** functional
- **status:** active

### ex_zipper.traversal.I2 — find_all/2 returns a zipper per match, in walk order
- **scope:** `ExZipper.Zipper.find_all/2`
- **must:** return one zipper focused on each node, from the focus onward, for which `fun` is truthy, in depth-first order; `[]` when nothing matches; each zipper is an independent snapshot, so editing one does not change another
- **kind:** functional
- **status:** active

### ex_zipper.traversal.I3 — map/2 replaces every node from the focus onward
- **scope:** `ExZipper.Zipper.map/2`
- **must:** replace every node visited by the walk from the focus to the end with `fun.(node)`, calling `fun` once per visited node, and return a zipper focused on the rebuilt root that is not at the end; nodes before the focus are left alone; raise `:map_end` when called at the end of a walk
- **kind:** functional
- **record:** end-is-terminal
- **status:** active

### ex_zipper.traversal.I4 — map/2 updates a branch before visiting its children
- **scope:** `ExZipper.Zipper.map/2`
- **must:** apply `fun` to a branch before descending, so the walk visits the children of the branch `fun` returned, not of the original
- **kind:** ordering
- **record:** map-branch-first
- **status:** active
