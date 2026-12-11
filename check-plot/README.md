# CHECKPLOT AutoLISP Routine

`check-plot.lsp` adds the `CHECKPLOT` command for a quick drawing check before
plotting.

## What it does

1. Asks whether to run AutoCAD's `SPELL` command. Press Enter or choose `No`
   to skip spelling; choose `Yes` to run it.
2. Searches drawing-space objects for text displaying AutoCAD's `####` field
   evaluation failure marker and verifies that the object has an `ACAD_FIELD`
   extension dictionary.
3. Places matching objects in the persistent AutoCAD group `BRKLINKS` and
   highlights them.

When broken fields are found, the command line reports:

```text
Broken field expresions found and added to selection set BRKLINKS
```

The objects are left highlighted. Run `UPDATEFIELD` and press Enter to
reevaluate the highlighted objects. The group is refreshed on each run and
contains only objects found by that run. `BRKLINKS` is reserved for this
routine; any existing group with that name is replaced.

## Installation

1. Load [check-plot.lsp](check-plot.lsp) using APPLOAD or by dragging it into
   the AutoCAD window.
2. Run `CHECKPLOT` at the command line.

The routine uses Visual LISP / ActiveX and is intended for AutoCAD on Windows.
