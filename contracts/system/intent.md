# ExZipper

## Purpose

ExZipper is an Elixir implementation of Huet's zipper, modelled on Clojure's
`clojure.zip`. A zipper holds a tree and a focus inside it, plus enough
context to move the focus, edit the tree at the focus, and rebuild the whole
tree from wherever the focus is. The library is pure data: no processes, no
application, no configuration.

## Scope

ExZipper owns:

- building a zipper from three tree functions (`branch?`, `children`,
  `make_node`), from a module implementing `ExZipper.Tree`, or from a nested
  list;
- moving the focus (up, down, left, right, the extreme siblings, and a
  depth-first walk forwards and backwards);
- editing at the focus (replace, edit, insert siblings, insert and append
  children, remove);
- whole-walk traversals (`to_list/1`, `find/2`, `find_all/2`, `map/2`);
- the `ExZipper.Error` exception and its reasons;
- the `Inspect` rendering of a zipper.

ExZipper does not own the shape of the tree. Whatever the three tree
functions say is a branch, a child list or a rebuilt node is taken as given.

## Cross-cutting invariants

- Every operation returns a new value; no zipper is ever mutated.
- Every operation on a zipper that cannot be performed raises
  `ExZipper.Error`, never returns an error tuple and never crashes with a
  `FunctionClauseError`. A constructor given an argument of the wrong type
  is a caller's programming error and raises `FunctionClauseError` from its
  guard (record `guard-clause-argument-errors`).
- The end of a depth-first walk is a terminal state left only by `root/1`.
