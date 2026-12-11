# User LISP routines

This directory is reserved for personal files in the installed repository.
The updater excludes it from update comparisons and file synchronization, so
files placed here are preserved unchanged across repository updates.

If you place an `acaddoc.lsp` directly in this directory, the startup routine
loads it after repository routines and `ECSETVARS`. Loading the file executes
its top-level AutoLISP code. Other `.lsp` files in this directory and its
subdirectories are preserved but are not automatically loaded.

If secure load is enabled, add the installed repository folder as an AutoCAD
Trusted Location with subfolders included. See the [startup updater guide](../auto-run/README.md).
