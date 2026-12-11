# ECSETVARS AutoLISP Routine

`set-sysvar.lsp` adds the `ECSETVARS` command to AutoCAD. The command applies
a small drawing configuration and reports whether any system variables changed.

## Configured system variables

| System variable | Value | Purpose |
| --- | --- | --- |
| `DIMASSOC` | `2` | Associates dimension elements as an object and creates dimensions composed of multiple elements. |
| `FRAME` | `0` | Hides frames for supported external content. |
| `WIPEOUTFRAME` | `0` | Hides wipeout frames. |

The routine reads each current value before making a change. A variable is
passed to `setvar` only when its current value differs from the configured
value.

## Installation

1. Open the drawing in AutoCAD.
2. Load [set-sysvar.lsp](set-sysvar.lsp) using APPLOAD or by dragging the file
   into the AutoCAD window.
3. Run `ECSETVARS` at the command line.

For automatic startup use, place or load this file through the repository's
startup routine. The AutoCAD startup routine loads the repository's `.lsp`
files and then runs `ECSETVARS`.

## Usage

Run:

```text
ECSETVARS
```

The command applies the configured values. If one or more values were changed,
it prints a list of the changed variable names:

```text
Changed system variable(s): DIMASSOC FRAME WIPEOUTFRAME
```

If every configured value already matches, it prints:

```text
No changes made; all requested values are already set.
```

## Behavior and notes

- The routine changes settings for the current drawing and any active
  document context that owns these variables.
- It changes only `DIMASSOC`, `FRAME`, and `WIPEOUTFRAME`; other drawing
  system variables are left untouched.
- The command reports variable names in a stable order based on the change
  list.
- Use of `setvar` is skipped for variables that already have the requested
  value.

## Maintainer notes

To change the applied configuration, update the `settings` association list
in [set-sysvar.lsp](set-sysvar.lsp). Each entry uses:

```lisp
("VARIABLE_NAME" . value)
```

For example:

```lisp
("DIMASSOC" . 2)
```
