# AutoCAD startup updater

The executed `acaddoc.lsp` belongs in a user-writable AutoCAD Support folder.
When a drawing opens, it downloads the latest `main` branch archive and
installs repository changes under
`<user Support folder>\Edge-Construction-Specialties-AutoLISP`.

The updater excludes `user-lisp-routines` from update comparisons and file
syncs. Existing contents in that directory are not copied, overwritten,
deleted, or otherwise changed during updates. The support-folder bootstrap is
updated from the repository's `auto-run/acaddoc.lsp`. If it changed, the new
bootstrap runs immediately for the current drawing using a one-time handoff;
it does not repeat the download or recursively load itself. If Windows cannot
replace the Support-folder file while it is in use, the updated repository copy
runs for the current drawing instead, and the Support-folder copy can be
retried on a later drawing.

After updating, startup recursively loads repository `.lsp` files except those
in `user-lisp-routines` and any `acaddoc.lsp` file. It then runs `ECSETVARS`.
If `<repository>\user-lisp-routines\acaddoc.lsp` exists, that file is loaded
last, which executes its top-level AutoLISP code. Other user-provided `.lsp`
files in `user-lisp-routines` are preserved but are not automatically loaded.

## Install

1. Copy this folder's `acaddoc.lsp` into a user-writable AutoCAD Support folder
   listed in AutoCAD's **Support File Search Path**. If that folder already
   has an `acaddoc.lsp`, merge this routine into it rather than overwriting the
   existing startup file.
2. Open a drawing with internet access. AutoCAD must be able to run Windows
   PowerShell; the updater uses it to download the GitHub ZIP archive.
3. If secure load is enabled, add the Support folder containing the bootstrap
   and `<user Support folder>\Edge-Construction-Specialties-AutoLISP` as
   Trusted Locations in AutoCAD **OPTIONS**. Include subfolders for the
   repository location.

Updates and load failures are reported at the AutoCAD command line. If an
update fails and an installed repository exists, the installed copy is used.
