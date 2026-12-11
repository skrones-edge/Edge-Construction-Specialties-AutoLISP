(vl-load-com)

(defun ecs:ps-quote (value / result position)
  (setq result "")
  (while (setq position (vl-string-search "'" value))
    (setq result
      (strcat result (substr value 1 position) "''")
      value (substr value (+ position 2))
    )
  )
  (strcat "'" result value "'")
)

(defun ecs:user-support-path (/ paths appdata position candidate found)
  (setq paths (getenv "ACAD")
        appdata (getenv "APPDATA"))
  (while (and paths (not found))
    (setq position (vl-string-search ";" paths))
    (if position
      (setq candidate (substr paths 1 position)
            paths (substr paths (+ position 2)))
      (setq candidate paths
            paths nil)
    )
    (setq candidate (vl-string-right-trim "\\/" candidate))
    (if (and appdata
             (/= candidate "")
             (vl-string-search (strcase appdata) (strcase candidate))
             (= (strcase (vl-filename-base candidate)) "SUPPORT")
             (vl-file-directory-p candidate))
      (setq found candidate)
    )
  )
  found
)

(defun ecs:write-update-script (script-path error-path status-path target / stream)
  (setq stream (open script-path "w"))
  (if stream
    (progn
      (write-line "$ErrorActionPreference = 'Stop'" stream)
      (write-line (strcat "$target = " (ecs:ps-quote target)) stream)
      (write-line (strcat "$errorPath = " (ecs:ps-quote error-path)) stream)
      (write-line (strcat "$statusPath = " (ecs:ps-quote status-path)) stream)
      (write-line "$suffix = [guid]::NewGuid().ToString('N')" stream)
      (write-line "$stage = $target + '.new-' + $suffix" stream)
      (write-line "$backup = $target + '.old-' + $suffix" stream)
      (write-line "$work = Join-Path $env:TEMP ('ecs-autolisp-' + [guid]::NewGuid().ToString('N'))" stream)
      (write-line "try {" stream)
      (write-line "  New-Item -ItemType Directory -Path $work | Out-Null" stream)
      (write-line "  $archive = Join-Path $work 'repo.zip'" stream)
      (write-line "  $extract = Join-Path $work 'extract'" stream)
      (write-line "  Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/skrones-edge/Edge-Construction-Specialties-AutoLISP/archive/refs/heads/main.zip' -OutFile $archive" stream)
      (write-line "  Expand-Archive -LiteralPath $archive -DestinationPath $extract" stream)
      (write-line "  $source = Join-Path $extract 'Edge-Construction-Specialties-AutoLISP-main'" stream)
      (write-line "  if (-not (Test-Path -LiteralPath $source -PathType Container)) { throw 'The downloaded repository archive has an unexpected layout.' }" stream)
      (write-line "  if (-not (Get-ChildItem -LiteralPath $source -Filter '*.lsp' -Recurse -File)) { throw 'The downloaded repository contains no LISP files.' }" stream)
      (write-line "  $userFolder = 'user-lisp-routines'" stream)
      (write-line "  $sourceUserReadme = Join-Path (Join-Path $source $userFolder) 'README.md'" stream)
      (write-line "  $targetUser = Join-Path $target $userFolder" stream)
      (write-line "  if (Test-Path -LiteralPath $targetUser -PathType Leaf) { throw 'The installed user-lisp-routines path is not a directory.' }" stream)
      (write-line "  if (Test-Path -LiteralPath $sourceUserReadme -PathType Leaf) {" stream)
      (write-line "    if (-not (Test-Path -LiteralPath $targetUser -PathType Container)) { New-Item -ItemType Directory -Path $targetUser -Force | Out-Null }" stream)
      (write-line "    $targetUserReadme = Join-Path $targetUser 'README.md'" stream)
      (write-line "    if (-not (Test-Path -LiteralPath $targetUserReadme)) { Copy-Item -LiteralPath $sourceUserReadme -Destination $targetUserReadme }" stream)
      (write-line "  }" stream)
      (write-line "  $sourceRoot = (Get-Item -LiteralPath $source).FullName" stream)
      (write-line "  $sourceFiles = @(Get-ChildItem -LiteralPath $source -File -Recurse -Force | Where-Object { -not ($_.FullName.Substring($sourceRoot.Length).StartsWith(('\\' + $userFolder + '\\'), [System.StringComparison]::OrdinalIgnoreCase)) } | ForEach-Object {" stream)
      (write-line "    $_.FullName.Substring($sourceRoot.Length) + '|' + (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash" stream)
      (write-line "  } | Sort-Object)" stream)
      (write-line "  $targetFiles = @()" stream)
      (write-line "  if (Test-Path -LiteralPath $target -PathType Container) {" stream)
      (write-line "    $targetRoot = (Get-Item -LiteralPath $target).FullName" stream)
      (write-line "    $targetFiles = @(Get-ChildItem -LiteralPath $target -File -Recurse -Force | Where-Object { -not ($_.FullName.Substring($targetRoot.Length).StartsWith(('\\' + $userFolder + '\\'), [System.StringComparison]::OrdinalIgnoreCase)) } | ForEach-Object {" stream)
      (write-line "      $_.FullName.Substring($targetRoot.Length) + '|' + (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash" stream)
      (write-line "    } | Sort-Object)" stream)
      (write-line "  }" stream)
      (write-line "  if (($sourceFiles.Count -eq $targetFiles.Count) -and -not (Compare-Object $sourceFiles $targetFiles)) {" stream)
      (write-line "    [System.IO.File]::WriteAllText($statusPath, 'current')" stream)
      (write-line "    exit 0" stream)
      (write-line "  }" stream)
      (write-line "  if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }" stream)
      (write-line "  Copy-Item -LiteralPath $source -Destination $stage -Recurse" stream)
      (write-line "  $stageUser = Join-Path $stage $userFolder" stream)
      (write-line "  if (-not (Test-Path -LiteralPath $target -PathType Container)) { New-Item -ItemType Directory -Path $target -Force | Out-Null }" stream)
      (write-line "  New-Item -ItemType Directory -Path $backup -Force | Out-Null" stream)
      (write-line "  & robocopy.exe $target $backup /MIR /XD $targetUser /R:2 /W:1 /NFL /NDL /NJH /NJS | Out-Null" stream)
      (write-line "  $backupExit = $LASTEXITCODE" stream)
      (write-line "  if ($backupExit -ge 8) { Remove-Item -LiteralPath $backup -Recurse -Force; throw ('Unable to back up managed repository files (robocopy exit code ' + $backupExit + ').') }" stream)
      (write-line "  try {" stream)
      (write-line "    & robocopy.exe $stage $target /MIR /XD $stageUser $targetUser /R:2 /W:1 /NFL /NDL /NJH /NJS | Out-Null" stream)
      (write-line "    $updateExit = $LASTEXITCODE" stream)
      (write-line "    if ($updateExit -ge 8) { throw ('Managed repository update failed (robocopy exit code ' + $updateExit + ').') }" stream)
      (write-line "  } catch {" stream)
      (write-line "    $updateError = $_.Exception.Message" stream)
      (write-line "    & robocopy.exe $backup $target /MIR /XD $targetUser /R:2 /W:1 /NFL /NDL /NJH /NJS | Out-Null" stream)
      (write-line "    $restoreExit = $LASTEXITCODE" stream)
      (write-line "    if ($restoreExit -ge 8) { throw ('Managed update failed and rollback also failed (robocopy exit code ' + $restoreExit + '). Backup retained at ' + $backup + '. Original error: ' + $updateError) }" stream)
      (write-line "    Remove-Item -LiteralPath $backup -Recurse -Force" stream)
      (write-line "    throw ('Managed update failed; previous managed files were restored. ' + $updateError)" stream)
      (write-line "  }" stream)
      (write-line "  Remove-Item -LiteralPath $backup -Recurse -Force" stream)
      (write-line "  [System.IO.File]::WriteAllText($statusPath, 'updated')" stream)
      (write-line "} catch {" stream)
      (write-line "  [System.IO.File]::WriteAllText($errorPath, $_.Exception.Message)" stream)
      (write-line "  exit 1" stream)
      (write-line "} finally {" stream)
      (write-line "  if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }" stream)
      (write-line "  if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }" stream)
      (write-line "}" stream)
      (close stream)
      T
    )
    nil
  )
)

(defun ecs:update-repository (target / script-path error-path status-path command shell exit-code stream message status result)
  (setq script-path (vl-filename-mktemp "ecs-autolisp-update" nil ".ps1")
        error-path (vl-filename-mktemp "ecs-autolisp-error" nil ".txt")
        status-path (vl-filename-mktemp "ecs-autolisp-status" nil ".txt"))
  (if (not (ecs:write-update-script script-path error-path status-path target))
    (progn
      (vl-file-delete script-path)
      (vl-file-delete error-path)
      (vl-file-delete status-path)
      (princ "\nUnable to create the repository update script.")
      nil
    )
    (progn
      (setq command
        (strcat
          "powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File \""
          script-path
          "\""
        )
        shell (vl-catch-all-apply 'vlax-create-object (list "WScript.Shell"))
      )
      (if (vl-catch-all-error-p shell)
        (progn
          (princ (strcat "\nUnable to start PowerShell: " (vl-catch-all-error-message shell)))
          (setq exit-code 1)
        )
        (progn
          (setq exit-code
            (vl-catch-all-apply
              'vlax-invoke-method
              (list shell 'Run command 0 :vlax-true)
            )
          )
          (vlax-release-object shell)
          (if (vl-catch-all-error-p exit-code)
            (progn
              (princ (strcat "\nRepository update could not run: " (vl-catch-all-error-message exit-code)))
              (setq exit-code 1)
            )
          )
        )
      )
      (vl-file-delete script-path)
      (if (= exit-code 0)
        (progn
          (setq stream (open status-path "r")
                status (if stream (read-line stream)))
          (if stream (close stream))
          (vl-file-delete error-path)
          (vl-file-delete status-path)
          (cond
            ((equal status "updated") (setq result 'updated))
            ((equal status "current") (setq result 'current))
            (T (princ "\nRepository updater finished without a status result."))
          )
          result
        )
        (progn
          (setq stream (open error-path "r")
                message (if stream (read-line stream)))
          (if stream (close stream))
          (vl-file-delete error-path)
          (vl-file-delete status-path)
          (if message
            (princ (strcat "\nRepository update failed: " message))
            (princ "\nRepository update failed. Check network access, PowerShell availability, and folder permissions.")
          )
          nil
        )
      )
    )
  )
)

(defun ecs:repo-folders (directory / folders subdirectories subdirectory path)
  (setq folders (list directory)
        subdirectories (vl-directory-files directory nil -1))
  (foreach subdirectory subdirectories
    (if (and (/= subdirectory ".")
             (/= subdirectory ".."))
      (progn
        (setq path (strcat directory "\\" subdirectory))
        (if (vl-file-directory-p path)
          (setq folders (append folders (ecs:repo-folders path)))
        )
      )
    )
  )
  folders
)

(defun ecs:path-in-list-p (path paths / position candidate found)
  (while (and paths (not found))
    (setq position (vl-string-search ";" paths))
    (if position
      (setq candidate (substr paths 1 position)
            paths (substr paths (+ position 2)))
      (setq candidate paths
            paths nil)
    )
    (setq candidate (vl-string-right-trim "\\/" candidate))
    (if (= (strcase path) (strcase candidate))
      (setq found T)
    )
  )
  found
)

(defun ecs:trust-repo-folders (directory / paths folders folder new-paths added result)
  (setq paths (getvar "TRUSTEDPATHS")
        new-paths paths
        folders (ecs:repo-folders directory)
        added 0)
  (foreach folder folders
    (if (not (ecs:path-in-list-p folder new-paths))
      (progn
        (setq new-paths
          (strcat
            (if (or (not new-paths) (= new-paths ""))
              ""
              (strcat (vl-string-right-trim ";" new-paths) ";")
            )
            folder
          )
          added (1+ added)
        )
      )
    )
  )
  (if (> added 0)
    (progn
      (setq result
        (vl-catch-all-apply
          'setvar
          (list "TRUSTEDPATHS" new-paths)
        )
      )
      (if (vl-catch-all-error-p result)
        (progn
          (princ
            (strcat "\nUnable to add repository folders to TRUSTEDPATHS: "
                    (vl-catch-all-error-message result))
          )
          nil
        )
        (progn
          (princ
            (strcat "\nAdded " (itoa added)
                    " repository folder(s) to TRUSTEDPATHS. If AutoCAD still prompts, add the repository root as a Trusted Location in OPTIONS and include subfolders.")
          )
          T
        )
      )
    )
    (progn
      (princ "\nAll repository folders are already listed in TRUSTEDPATHS.")
      T
    )
  )
)

(defun ecs:load-lisp-file (path / file result)
  (setq file (vl-filename-nondirectory path)
        result
    (vl-catch-all-apply 'load (list path))
  )
  (if (vl-catch-all-error-p result)
    (progn
      (setq *ecs-load-failed* (1+ *ecs-load-failed*))
      (princ
        (strcat "\nFailed to load " file ": "
                (vl-catch-all-error-message result))
      )
    )
    (setq *ecs-load-count* (1+ *ecs-load-count*))
  )
)

(defun ecs:load-lisp-tree (directory excluded-directory / files subdirectories file path)
  (setq files (vl-directory-files directory "*.lsp" 1))
  (foreach file files
    (if (/= (strcase file) "ACADDOC.LSP")
      (ecs:load-lisp-file (strcat directory "\\" file))
    )
  )
  (setq subdirectories (vl-directory-files directory nil -1))
  (foreach file subdirectories
    (setq path (strcat directory "\\" file))
    (if (and (/= file ".")
             (/= file "..")
             (vl-file-directory-p path)
             (or (not excluded-directory)
                 (/= (strcase path) (strcase excluded-directory))))
      (ecs:load-lisp-tree path excluded-directory)
    )
  )
)

(defun ecs:update-and-load (/ support-path repository-path user-routines-path user-acaddoc-path update-status result)
  (setq support-path (ecs:user-support-path))
  (if (not support-path)
    (princ "\nCould not find an existing user Support folder in AutoCAD's ACAD support paths.")
    (progn
      (setq repository-path
        (strcat support-path "\\Edge-Construction-Specialties-AutoLISP")
            user-routines-path
        (strcat repository-path "\\user-lisp-routines")
            user-acaddoc-path
        (strcat user-routines-path "\\acaddoc.lsp")
      )
      (princ "\nChecking for repository updates...")
      (setq update-status (ecs:update-repository repository-path))
      (cond
        ((eq update-status 'updated)
          (princ
            (strcat "\nRepository updates downloaded and installed to: "
                    repository-path)
          )
        )
        ((eq update-status 'current)
          (princ "\nNo updates found; the installed copy is current.")
        )
      )
      (if (or update-status (vl-file-directory-p repository-path))
        (progn
          (if (not update-status)
            (princ "\nLoading the previously installed copy.")
          )
          (if (ecs:trust-repo-folders repository-path)
            (progn
              (setq *ecs-load-count* 0
                    *ecs-load-failed* 0)
              (ecs:load-lisp-tree repository-path user-routines-path)
              (setq result
                (vl-catch-all-apply 'c:ECSETVARS nil)
              )
              (if (vl-catch-all-error-p result)
                (princ
                  (strcat "\nUnable to run ECSETVARS: "
                          (vl-catch-all-error-message result))
                )
              )
              (if (vl-file-directory-p user-routines-path)
                (progn
                  (if (vl-file-systime user-acaddoc-path)
                    (ecs:load-lisp-file user-acaddoc-path)
                  )
                  (ecs:load-lisp-tree user-routines-path nil)
                )
              )
              (princ
                (strcat "\nLoaded " (itoa *ecs-load-count*)
                        " LISP file(s); " (itoa *ecs-load-failed*)
                        " failed.")
              )
            )
          )
        )
      )
    )
  )
  (princ)
)

(ecs:update-and-load)