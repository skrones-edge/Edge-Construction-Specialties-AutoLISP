# User LISP routines

Place your personal AutoLISP `.lsp` files in this folder. The auto-run
startup routine loads them after the repository's managed routines and
`ECSETVARS`, so your definitions can override existing commands or functions.

If you place an `acaddoc.lsp` directly in this folder, it is loaded first
among your custom routines. Other `.lsp` files that are not named
`acaddoc.lsp` in this folder and its subfolders are loaded afterward.
`acaddoc.lsp` files in the managed repository and in user subfolders are not
loaded automatically.

This folder is excluded from update checks and preserved when the managed
repository is updated. The updater does not manage or replace files you put
here. It copies this README into the installed folder only if it is missing.
Keep your own backups and remove routines you no longer want loaded.

If secure load is enabled, add the installed repository folder as an AutoCAD
Trusted Location with subfolders included. See [the auto-run setup guide](../auto-run/README.md).
