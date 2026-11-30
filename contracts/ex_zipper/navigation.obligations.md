---
modules:
  - ExZipper.Zipper.Navigation
---

# ex_zipper.navigation

## Purpose

Moves the focus: one step up, down, left or right, to the extreme sibling,
and forwards or backwards through a depth-first walk. Every move returns a
new zipper or raises `ExZipper.Error`.

### ex_zipper.navigation.I1 — down/1 moves to the leftmost child
- **scope:** `ExZipper.Zipper.down/1`
- **must:** focus the first child of the focus, with the other children as its right siblings and no left siblings; raise `:down_from_leaf` on a leaf, `:down_from_empty_branch` on a branch with no children, and `:down_from_end` at the end of a walk
- **kind:** functional
- **status:** active

### ex_zipper.navigation.I2 — up/1 rebuilds the parent from its current children
- **scope:** `ExZipper.Zipper.up/1`
- **must:** focus the parent, rebuilt with the zipper's `make_node` from the original parent and its current children (left siblings, focus, right siblings, in order), so edits made below are kept; raise `:up_from_root` at the root and `:up_from_end` at the end of a walk
- **kind:** functional
- **status:** active

### ex_zipper.navigation.I3 — right/1 and left/1 move one sibling
- **scope:** `ExZipper.Zipper.right/1`, `ExZipper.Zipper.left/1`
- **must:** focus the next sibling to the right or left; raise `:right_from_root`/`:left_from_root` at the root, `:right_from_rightmost`/`:left_from_leftmost` when there is no such sibling, and `:right_from_end`/`:left_from_end` at the end of a walk
- **kind:** functional
- **status:** active

### ex_zipper.navigation.I4 — rightmost/1 and leftmost/1 move to the extreme sibling
- **scope:** `ExZipper.Zipper.rightmost/1`, `ExZipper.Zipper.leftmost/1`
- **must:** focus the last or first sibling at the focus's depth, keeping every other sibling in order; return the zipper unchanged when already there; raise `:rightmost_from_root`/`:leftmost_from_root` at the root and `:rightmost_from_end`/`:leftmost_from_end` at the end of a walk
- **kind:** functional
- **status:** active

### ex_zipper.navigation.I5 — next/1 walks the tree depth-first, in pre-order
- **scope:** `ExZipper.Zipper.next/1`
- **must:** move to the first child if the focus has one, else the right sibling, else the right sibling of the nearest ancestor that has one; leaves and empty branches are visited and never raise
- **kind:** ordering
- **record:** clojure-zip-semantics
- **status:** active

### ex_zipper.navigation.I6 — The end of a walk is terminal
- **scope:** `ExZipper.Zipper.next/1`, every function that moves or changes the zipper
- **must:** after the last node, `next/1` returns a zipper at the end of the walk focused on the rebuilt root; from there `next/1` raises `:next_of_end` and every other move raises its `_end` reason, until `root/1` is called
- **why:** in 0.1.x `next/1` at the end returned the same zipper forever and other moves crashed with `FunctionClauseError` (CHANGELOG 1.0.0)
- **kind:** functional
- **record:** end-is-terminal
- **status:** active

### ex_zipper.navigation.I7 — prev/1 walks the tree backwards
- **scope:** `ExZipper.Zipper.prev/1`
- **must:** move to the node visited just before the focus by `next/1`: the deepest rightmost descendant of the left sibling, or the left sibling itself, or the parent when there is no left sibling; return the zipper unchanged at the root; raise `:prev_of_end` at the end of a walk
- **kind:** ordering
- **status:** active

### ex_zipper.navigation.I8 — Navigating without editing never changes the tree
- **scope:** every navigation function, with `ExZipper.Zipper.root/1`
- **must:** for any tree and any sequence of successful moves, `root/1` followed by `node/1` returns a tree equal to the original
- **kind:** functional
- **status:** active
