# AutoCAD startup updater

`acaddoc.lsp` downloads the latest `main` branch archive of this repository
when a drawing opens, compares it with the installed copy, and replaces that
copy only when files have changed. It then loads every `.lsp` file in the
managed copy. Files in `user-lisp-routines` are not included in update checks
or replaced by updates; they are loaded after the managed routines and
`ECSETVARS`, so user definitions can override them. The startup file itself is
excluded from recursive loading. The command line reports when no updates are
found or the destination when updates are installed. Before loading, it adds
the repository root and its subfolders to AutoCAD's `TRUSTEDPATHS` setting,
preserving existing entries. This runtime update may not prevent AutoCAD's
secure-load prompt for the downloaded files; configure the installed
repository root as a Trusted Location in AutoCAD OPTIONS, with subfolders
included. It does not trust folders outside this repository.

Place custom `.lsp` files in
`<user Support folder>\Edge-Construction-Specialties-AutoLISP\user-lisp-routines`.
The updater preserves this folder's installed contents across repository
updates.

## Install

1. Copy `acaddoc.lsp` into a user-writable AutoCAD Support folder listed in
   AutoCAD's **Support File Search Path** (the `ACAD` environment variable).
   If that folder already has an `acaddoc.lsp`, merge this routine into it
   rather than overwriting the existing startup file.
2. Ensure the Support folder containing `acaddoc.lsp` is an AutoCAD
   **Trusted Location** if secure load is enabled.
3. Open a drawing with internet access. AutoCAD must be able to run Windows
   PowerShell; the updater uses it to download the GitHub ZIP archive.
4. If AutoCAD prompts when loading files from the downloaded repository, add
   `<user Support folder>\Edge-Construction-Specialties-AutoLISP` as a
   **Trusted Location** in **OPTIONS** and enable **Include subfolders**.
   Trusted Locations are profile-specific, so repeat this for each AutoCAD
   profile/version where the routines are used. Restart AutoCAD after changing
   the setting.

The repository is installed to
`<user Support folder>\Edge-Construction-Specialties-AutoLISP`. Each drawing
open checks for the latest version before loading the scripts. A failed
download or update is reported at the AutoCAD command line and does not
replace a working installation. If an installed copy exists, it is loaded
when an update fails.
