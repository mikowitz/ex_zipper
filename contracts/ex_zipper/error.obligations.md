---
modules:
  - ExZipper.Error
  - ExZipper
---

# ex_zipper.error

## Purpose

`ExZipper.Error` is the one way a zipper operation reports that it cannot
be performed. Callers rescue it and branch on `:reason`.

### ex_zipper.error.I1 — Every failure raises ExZipper.Error with a reason and the focus
- **scope:** `ExZipper.Error`, every public function of `ExZipper.Zipper` that operates on a zipper and can fail (constructor argument errors are `ex_zipper.zipper.I14` and `ex_zipper.zipper.I15`)
- **must:** raise `ExZipper.Error` whose `:reason` is the atom naming the failure and whose `:focus` is the node focused when it failed (the root at the end of a walk); never return an `{:error, _}` tuple, and never let the failure surface as `FunctionClauseError` at a later step
- **why:** 0.1.x returned tuples, so pipelines crashed one step after the real failure (CHANGELOG 1.0.0)
- **kind:** functional
- **record:** raise-on-failure
- **status:** active

### ex_zipper.error.I2 — The reason atoms are a fixed public set
- **scope:** `ExZipper.Error`
- **must:** the reasons callers can match on are exactly `:down_from_leaf`, `:down_from_empty_branch`, `:up_from_root`, `:right_from_root`, `:right_from_rightmost`, `:left_from_root`, `:left_from_leftmost`, `:rightmost_from_root`, `:leftmost_from_root`, `:prev_of_end`, `:next_of_end`, `:lefts_of_root`, `:rights_of_root`, `:children_of_leaf`, `:insert_left_of_root`, `:insert_right_of_root`, `:insert_child_of_leaf`, `:append_child_of_leaf`, `:append_child_of_end`, `:remove_root`, `:down_from_end`, `:up_from_end`, `:right_from_end`, `:left_from_end`, `:lefts_of_end`, `:rights_of_end`, `:insert_left_of_end`, `:insert_right_of_end`, `:insert_child_of_end`, `:path_of_end`, `:rightmost_from_end`, `:leftmost_from_end`, `:remove_end`, `:replace_end`, `:edit_end`, `:map_end`
- **why:** callers pattern-match on these atoms; renaming one is a breaking change
- **kind:** persisted-format
- **status:** active

### ex_zipper.error.I3 — Every reason has its own readable message
- **scope:** `ExZipper.Error.message/1`
- **must:** return a distinct, non-empty message for each reason in I2, and `"ExZipper error: <inspected reason>"` for any other reason
- **kind:** functional
- **status:** active
