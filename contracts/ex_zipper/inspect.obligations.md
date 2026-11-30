---
modules:
  - Inspect.ExZipper.Zipper
---

# ex_zipper.inspect

## Purpose

Renders a zipper for IEx and logs as its focus plus a hint of where it is,
instead of the raw struct with its stored functions and crumbs.

### ex_zipper.inspect.I1 — Inspect shows the focus and where it sits
- **scope:** `Inspect.ExZipper.Zipper.inspect/2`
- **must:** render `#ExZipper.Zipper<FOCUS ...>` at the root, `#ExZipper.Zipper<... FOCUS ...>` below the root (the last node of a walk included), and `#ExZipper.Zipper<... FOCUS>` at the end of a walk, where FOCUS is the focus rendered with its own `Inspect` implementation
- **kind:** persisted-format
- **status:** active

### ex_zipper.inspect.I2 — Inspect hides the internals and honours inspect options
- **scope:** `Inspect.ExZipper.Zipper.inspect/2`
- **must:** never include the stored functions or crumbs; apply the caller's inspect options (such as `:limit` and `:charlists`) to the focus
- **kind:** functional
- **status:** active
