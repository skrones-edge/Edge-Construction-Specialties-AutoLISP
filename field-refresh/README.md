# FIELDREFRESH AutoLISP Routine

`field-refresh.lsp` adds the `FIELDREFRESH` command for evaluating linked and
nested fields throughout a drawing.

## What it does

1. Reads field expressions on drawing entities, including attribute references,
   and follows referenced object IDs to determine the maximum linked-field
   depth.
2. Runs `REGENALL` and `UPDATEFIELD` on every layout, including Model space.
3. Repeats that layout refresh `maximum depth + 1` times.

The original current layout is restored when the command finishes or encounters
an error. The routine uses Visual LISP / ActiveX and is intended for AutoCAD on
Windows.

## Installation

Load [field-refresh.lsp](field-refresh.lsp) using APPLOAD or by dragging it into
the AutoCAD window, then run `FIELDREFRESH` at the command line.
