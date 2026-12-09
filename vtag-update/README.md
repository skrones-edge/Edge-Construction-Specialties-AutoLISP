# VTAGUPDATE AutoLISP Routine

`vtag-update.lsp` adds the `VTAGUPDATE` command. It processes each paper-space
layout, finds the `PAGE` attribute on its `PAGE LINK` block, and sets the `PAGE`
attribute on model-space `EDGE TAG BLOCK` references within that layout's
viewports to a field linked to the PAGE LINK attribute's `TextString`.

## Usage

1. Load `vtag-update.lsp` in AutoCAD using APPLOAD.
2. Run `VTAGUPDATE`.

The routine derives each enabled viewport's model-space rectangular bounds
from its view center, direction, twist, and height, then tests model-space block
extents against those bounds. It does not account for viewport
clipping boundaries or viewport-specific frozen layers.
