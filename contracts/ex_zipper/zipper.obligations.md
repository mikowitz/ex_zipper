---
modules:
  - ExZipper.Zipper
  - ExZipper.Tree
---

# ex_zipper.zipper

## Purpose

Builds zippers and answers questions about the focus: what it is, where it
sits, what surrounds it, and what the whole tree looks like. Covers the
three constructors, the `ExZipper.Tree` behaviour, and the query functions
on `ExZipper.Zipper` that neither move nor edit.

### ex_zipper.zipper.I1 — zipper/4 starts at the root with the given tree functions
- **scope:** `ExZipper.Zipper.zipper/4`
- **must:** return a zipper focused on `root`, at the root (`path/1` is `[]`, `end?/1` is false), that answers `branch?/1`, `children/1` and `make_node/3` with exactly the three functions given, in that argument order
- **why:** every other operation reads the tree only through these three functions
- **kind:** functional
- **status:** active

### ex_zipper.zipper.I2 — new/2 builds a zipper from an ExZipper.Tree module
- **scope:** `ExZipper.Zipper.new/2`, `ExZipper.Tree`
- **must:** return a zipper equivalent to `zipper(&mod.branch?/1, &mod.children/1, &mod.make_node/2, root)`; it does not check the callbacks exist, so a missing callback raises `UndefinedFunctionError` the first time the zipper calls it, not at creation
- **kind:** functional
- **record:** unchecked-tree-callbacks
- **status:** active

### ex_zipper.zipper.I3 — The Tree behaviour has exactly three required callbacks
- **scope:** `ExZipper.Tree`
- **must:** declare `branch?/1`, `children/1` and `make_node/2` as callbacks, none optional
- **kind:** functional
- **status:** active

### ex_zipper.zipper.I4 — list_zipper/1 zips nested lists
- **scope:** `ExZipper.Zipper.list_zipper/1`
- **must:** treat every list as a branch, a list's children as the list itself, and rebuild a node as its new children; anything that is not a list is a leaf
- **kind:** functional
- **status:** active

### ex_zipper.zipper.I5 — node/1 returns the focus
- **scope:** `ExZipper.Zipper.node/1`
- **must:** return the focused node, including at the end of a walk (where it is the root)
- **kind:** functional
- **status:** active

### ex_zipper.zipper.I6 — root/1 returns to the root with every edit applied
- **scope:** `ExZipper.Zipper.root/1`
- **must:** return a zipper focused on the root of the tree rebuilt with every edit made below; return the zipper unchanged when already at the root; leave the end state of a walk, focused on the root, so the zipper can be moved and edited again
- **kind:** functional
- **record:** end-is-terminal
- **status:** active

### ex_zipper.zipper.I7 — lefts/1 and rights/1 list the siblings in tree order
- **scope:** `ExZipper.Zipper.lefts/1`, `ExZipper.Zipper.rights/1`
- **must:** return the siblings left of and right of the focus, each list in left-to-right tree order; raise `ExZipper.Error` with `:lefts_of_root`/`:rights_of_root` at the root and `:lefts_of_end`/`:rights_of_end` at the end of a walk
- **kind:** functional
- **status:** active

### ex_zipper.zipper.I8 — path/1 lists the ancestors from the root down
- **scope:** `ExZipper.Zipper.path/1`
- **must:** return the nodes from the root down to the focus's parent, excluding the focus; `[]` at the root; raise `:path_of_end` at the end of a walk
- **kind:** functional
- **status:** active

### ex_zipper.zipper.I9 — branch?/1 and children/1 read the focus through the tree functions
- **scope:** `ExZipper.Zipper.branch?/1`, `ExZipper.Zipper.children/1`
- **must:** `branch?/1` is true for any branch, including one with no children; `children/1` returns the focus's children in order and raises `:children_of_leaf` on a leaf; both work at the end of a walk
- **kind:** functional
- **status:** active

### ex_zipper.zipper.I10 — make_node/3 delegates to the zipper's make_node function
- **scope:** `ExZipper.Zipper.make_node/3`
- **must:** return exactly what the zipper's `make_node` function returns for `node` and `children`, without moving or changing the zipper
- **kind:** functional
- **status:** active

### ex_zipper.zipper.I11 — end?/1 is true only after a walk is exhausted
- **scope:** `ExZipper.Zipper.end?/1`
- **must:** return true once `next/1` has moved past the last node, and false everywhere else, including at the root and on the last node itself
- **kind:** functional
- **status:** active

### ex_zipper.zipper.I12 — to_list/1 lists the nodes of a depth-first walk
- **scope:** `ExZipper.Zipper.to_list/1`
- **must:** return every node visited by `next/1` from the current focus to the end of the walk, in pre-order, starting with the focus; from the root that is every node of the tree, root first; at the end of a walk it is `[]`
- **kind:** ordering
- **status:** active

### ex_zipper.zipper.I13 — Zippers are immutable values
- **scope:** every public function of `ExZipper.Zipper`
- **must:** never change the zipper it is given; a zipper used again after any operation still has its original focus and tree
- **why:** callers keep earlier zippers as snapshots (`find_all/2` returns several), and Elixir callers expect value semantics
- **kind:** functional
- **status:** active

### ex_zipper.zipper.I14 — new/2 rejects a non-atom module with FunctionClauseError
- **scope:** `ExZipper.Zipper.new/2`, every non-atom first argument
- **must:** raise Elixir's `FunctionClauseError` for `ExZipper.Zipper.new/2` at the call, before any zipper is built, when `module` is not an atom; never `ExZipper.Error`, and never a zipper that fails later
- **kind:** functional
- **record:** guard-clause-argument-errors
- **status:** active

### ex_zipper.zipper.I15 — list_zipper/1 rejects a non-list with FunctionClauseError
- **scope:** `ExZipper.Zipper.list_zipper/1`, every non-list argument
- **must:** raise Elixir's `FunctionClauseError` for `ExZipper.Zipper.list_zipper/1` at the call when the argument is not a list; never `ExZipper.Error`, and never a zipper whose root is a single leaf
- **kind:** functional
- **record:** guard-clause-argument-errors
- **status:** active
