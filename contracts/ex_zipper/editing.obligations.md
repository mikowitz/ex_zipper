---
modules:
  - ExZipper.Zipper.Editing
---

# ex_zipper.editing

## Purpose

Changes the tree at the focus: replace or transform the focus, add siblings
or children around it, or remove it. Edits are local to the zipper and
become part of the tree when the zipper moves up or returns to the root.

### ex_zipper.editing.I1 — replace/2 and edit/2 change the focus
- **scope:** `ExZipper.Zipper.replace/2`, `ExZipper.Zipper.edit/2`
- **must:** `replace/2` makes the given node the focus; `edit/2` makes `fun.(focus)` the focus; neither moves the focus; both work at the root; both raise `:replace_end`/`:edit_end` at the end of a walk
- **kind:** functional
- **status:** active

### ex_zipper.editing.I2 — insert_left/2 and insert_right/2 add an adjacent sibling
- **scope:** `ExZipper.Zipper.insert_left/2`, `ExZipper.Zipper.insert_right/2`
- **must:** insert the node as the sibling immediately left or right of the focus, keeping the focus and every other sibling in place; raise `:insert_left_of_root`/`:insert_right_of_root` at the root and `:insert_left_of_end`/`:insert_right_of_end` at the end of a walk
- **kind:** functional
- **status:** active

### ex_zipper.editing.I3 — insert_child/2 and append_child/2 add a child to the focus
- **scope:** `ExZipper.Zipper.insert_child/2`, `ExZipper.Zipper.append_child/2`
- **must:** rebuild the focus with the zipper's `make_node`, with the new node as its first (`insert_child`) or last (`append_child`) child; the focus stays on the rebuilt branch; an empty branch accepts a child; raise `:insert_child_of_leaf`/`:append_child_of_leaf` on a leaf and `:insert_child_of_end`/`:append_child_of_end` at the end of a walk
- **kind:** functional
- **status:** active

### ex_zipper.editing.I4 — remove/1 deletes the focus and moves to the previous node
- **scope:** `ExZipper.Zipper.remove/1`
- **must:** delete the focus from the tree and focus the node `prev/1` would have reached: the deepest rightmost descendant of the left sibling, or that sibling if it is a leaf or empty branch, or the parent (without the removed node) when there is no left sibling; raise `:remove_root` at the root and `:remove_end` at the end of a walk
- **why:** in 0.1.x removing a node whose left sibling was a branch focused the sibling instead of its last descendant, contradicting the docs (CHANGELOG 1.0.0)
- **kind:** functional
- **record:** clojure-zip-semantics
- **status:** active

### ex_zipper.editing.I5 — Edits survive the rebuild to the root
- **scope:** every editing function, with `ExZipper.Zipper.root/1`
- **must:** after any edit, `root/1` returns the tree with exactly that change applied at the edited position and the rest of the tree unchanged, rebuilt through the zipper's own `make_node`
- **kind:** functional
- **status:** active
