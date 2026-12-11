# FIELDREFRESH AutoLISP Routine

`field-refresh.lsp` adds the `FIELDREFRESH` command for evaluating linked and
nested fields throughout a drawing.

## What it does

1. Prompts for the maximum linked-field depth, defaulting to `5`. Press Enter to
   accept the default or enter another nonnegative integer.
2. Runs `REGENALL` and `UPDATEFIELD` on every layout, including Model space.
3. Repeats that layout refresh `entered depth + 1` times (six passes at the
   default depth of `5`).

The original current layout is restored when the command finishes or encounters
an error. The routine uses Visual LISP / ActiveX and is intended for AutoCAD on
Windows.

## Installation

Load [field-refresh.lsp](field-refresh.lsp) using APPLOAD or by dragging it into
the AutoCAD window, then run `FIELDREFRESH` at the command line.
