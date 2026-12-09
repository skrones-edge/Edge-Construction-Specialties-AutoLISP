# VTAGUPDATE AutoLISP Routine

`vtag-update.lsp` adds the `VTAGUPDATE` command to AutoCAD. It updates the
`PAGE` attribute on model-space `EDGE TAG BLOCK` references with a field linked
to the `PAGE` attribute on the `PAGE LINK` block for the paper-space layout
whose viewport contains the tag.

## What it does

The command processes each paper-space layout independently:

1. Finds a `PAGE LINK` block reference on the layout.
2. Finds that block reference's attribute tagged `PAGE`.
3. Gets the attribute's full decimal ObjectID string.
4. Calculates the model-space bounds for each enabled viewport on the layout.
5. Finds model-space `EDGE TAG BLOCK` references whose bounding boxes overlap
   those viewport bounds.
6. Sets the `PAGE` attribute on each matching tag to an object-property field
   linked to the layout's PAGE LINK attribute.

The field has this structure:

```text
%<\AcObjProp Object(%<\_ObjId 2369581162320>%).TextString>%
```

The numeric value is generated at run time. The routine uses AutoCAD's
`GetObjectIdString` method to get a 64-bit decimal ObjectID; the legacy
`ObjectID` property can return an inadequate 32-bit value. The field refers to
the PAGE LINK **attribute reference**, because that object exposes the
`TextString` property used by the field.

## Viewport and block matching

For each layout viewport, the routine reads its DXF data, including:

- view center and target,
- view direction and twist,
- paper-space viewport width and height, and
- model-space view height.

It uses the viewport aspect ratio to calculate the model-space view width,
then builds the viewport rectangle's four corners in WCS. For each matching
model-space block reference, it gets the WCS bounding box, projects its eight
corners onto the viewport's horizontal and vertical axes, and tests whether
those projected extents overlap the viewport rectangle.

This tests the block's extents rather than only its insertion point. It can
therefore include a block whose insertion point lies just outside the viewport
when some of its geometry overlaps the visible area.

## Installation

1. Open the drawing in AutoCAD.
2. Load [vtag-update.lsp](vtag-update.lsp) using APPLOAD.
3. Run `VTAGUPDATE` at the command line.

The routine uses Visual LISP / ActiveX, so it is intended for AutoCAD on
Windows.

## Command output

The command reports, for each layout with a PAGE LINK source:

- enabled viewport count,
- model-space `EDGE TAG BLOCK` reference count,
- references whose bounding boxes overlap one or more viewports, and
- PAGE attributes updated.

It also prints the total number of PAGE attributes updated across the drawing.
Layouts without a PAGE LINK block containing a `PAGE` attribute are reported
as skipped.

## Requirements and behavior

- The source block must be named `PAGE LINK` and have an attribute tagged
  `PAGE` on the paper-space layout.
- Target references must be direct inserts in model space whose effective
  block name is `EDGE TAG BLOCK`.
- Target references must have an attribute tagged `PAGE`.
- The model-space extents of the target reference must overlap an enabled
  viewport's rectangular view bounds.
- If the same model-space tag is visible on more than one layout, its `PAGE`
  field is set once per matching layout. Since the tag is shared model-space
  content, the last processed matching layout's field remains on that tag.

Bounding-box overlap is a practical visibility test, not a full graphics
visibility calculation. It can include a block whose bounding box overlaps the
viewport even if the block's actual geometry does not. It does not account for
nonrectangular viewport clipping boundaries, viewport-specific frozen layers,
occlusion, or perspective views.

## Maintainer notes

- Helper functions use the `vtu:` prefix to avoid colliding with other loaded
  AutoLISP routines.
- `vtu:viewport-data` converts viewport DCS bounds to WCS using the viewport's
  target, direction, and twist.
- `vtu:object-overlaps-viewport-p` compares projected WCS bounding-box extents
  with one viewport's rectangular bounds.
- `vtu:get-page-link-id` intentionally returns the ObjectID of the `PAGE`
  attribute reference, not the PAGE LINK block reference.
- Attribute values are assigned through ActiveX `TextString` and updated
  immediately. AutoCAD may evaluate or display the field after a regen,
  depending on the drawing's field evaluation settings.

## Files

- [vtag-update.lsp](vtag-update.lsp): AutoLISP implementation of `VTAGUPDATE`.
