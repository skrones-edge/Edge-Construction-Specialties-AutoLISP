# FIELDREFRESH AutoLISP Routine

`field-refresh.lsp` adds the `FIELDREFRESH` command and a command reactor for
refreshing linked and nested fields before plotting or publishing.

## What it does

1. Before `PLOT` and `PUBLISH`, the reactor regenerates every layout through
   ActiveX and temporarily enables all `FIELDEVAL` triggers for the duration of
   the command.
2. `FIELDREFRESH` and `FR` run without prompting, using a depth of `5`.
   `-FIELDREFRESH` prompts for a different nonnegative depth, defaulting to `5`.
3. The manual command runs `REGENALL` and `UPDATEFIELD` on every layout,
   including Model space, for `depth + 1` passes (six passes at depth `5`).

The original current layout is restored when the command finishes or encounters
an error. The automatic reactor uses ActiveX regeneration because AutoCAD
commands cannot be started from a command-reactor callback. It restores the
original `FIELDEVAL` setting when plotting or publishing ends.

## Installation

Load [field-refresh.lsp](field-refresh.lsp) using APPLOAD or by dragging it into
the AutoCAD window, then run `FIELDREFRESH` or `FR` at the command line. Use
`-FIELDREFRESH` to choose another depth. To enable the reactor automatically in
every drawing, add the file to AutoCAD's Startup Suite or load it from
`acaddoc.lsp`.
