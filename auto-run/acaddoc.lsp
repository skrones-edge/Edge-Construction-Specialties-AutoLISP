(vl-load-com)

(defun ecs:ps-quote (value / result position)
  (setq result "")
  (while (setq position (vl-string-search "'" value))
    (setq result (strcat result (substr value 1 position) "''")
          value (substr value (+ position 2)))
  )
  (strcat "'" result value "'")
)

(defun ecs:support-directory (/ path)
  (setq path (findfile "acaddoc.lsp"))
  (if path
    (vl-filename-directory path)
  )
)

(defun ecs:repository-directories (directory / directories subdirectories name path)
  (setq directories (list directory)
        subdirectories (vl-directory-files directory nil -1))
  (foreach name subdirectories
    (if (and (/= name ".")
             (/= name ".."))
      (progn
        (setq path (strcat directory "\\" name))
        (if (vl-file-directory-p path)
          (setq directories
            (append directories (ecs:repository-directories path))
          )
        )
      )
    )
  )
  directories
)

(defun ecs:path-in-list-p (path path-list / position candidate found)
  (setq path (strcase (vl-string-right-trim "\\/" path))
        path-list (if path-list path-list ""))
  (while (and (/= path-list "") (not found))
    (setq position (vl-string-search ";" path-list))
    (if position
      (setq candidate (substr path-list 1 position)
            path-list (substr path-list (+ position 2)))
      (setq candidate path-list
            path-list "")
    )
    (setq candidate (strcase (vl-string-right-trim "\\/" candidate)))
    (if (= path candidate)
      (setq found T)
    )
  )
  found
)

(defun ecs:trust-repository (directory / paths new-paths folders folder added result)
  (setq paths (getvar "TRUSTEDPATHS")
        new-paths (if paths paths "")
        folders (ecs:repository-directories directory)
        added 0)
  (foreach folder folders
    (if (not (ecs:path-in-list-p folder new-paths))
      (progn
        (setq new-paths
          (strcat
            (if (= (vl-string-right-trim ";" new-paths) "")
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
                    " repository folder(s) to TRUSTEDPATHS.")
          )
          T
        )
      )
    )
    (progn
      (princ "\nAll repository folders are already in TRUSTEDPATHS.")
      T
    )
  )
)

(defun ecs:write-update-script (script-path error-path status-path target / stream)
  (setq stream (open script-path "w"))
  (if stream
    (progn
      (write-line "$ErrorActionPreference = 'Stop'" stream)
      (write-line (strcat "$target = " (ecs:ps-quote target)) stream)
      (write-line (strcat "$errorPath = " (ecs:ps-quote error-path)) stream)
      (write-line (strcat "$statusPath = " (ecs:ps-quote status-path)) stream)
      (write-line "$work = Join-Path $env:TEMP ('ecs-autolisp-' + [guid]::NewGuid().ToString('N'))" stream)
      (write-line "$userFolder = 'user-lisp-routines'" stream)
      (write-line "function Get-ManagedFiles($root) {" stream)
      (write-line "  $pending = New-Object 'System.Collections.Stack'" stream)
      (write-line "  $pending.Push($root)" stream)
      (write-line "  while ($pending.Count -gt 0) {" stream)
      (write-line "    $directory = $pending.Pop()" stream)
      (write-line "    Get-ChildItem -LiteralPath $directory -File -Force" stream)
      (write-line "    foreach ($child in (Get-ChildItem -LiteralPath $directory -Directory -Force)) {" stream)
      (write-line "      if (($child.Name -ine $userFolder) -and (($child.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -eq 0)) { $pending.Push($child.FullName) }" stream)
      (write-line "    }" stream)
      (write-line "  }" stream)
      (write-line "}" stream)
      (write-line "function Update-Bootstrap {" stream)
      (write-line "  $sourceFile = Join-Path (Join-Path $target 'auto-run') 'acaddoc.lsp'" stream)
      (write-line "  $targetFile = Join-Path (Split-Path -Parent $target) 'acaddoc.lsp'" stream)
      (write-line "  if (-not (Test-Path -LiteralPath $sourceFile -PathType Leaf)) { throw 'The repository bootstrap acaddoc.lsp was not found.' }" stream)
      (write-line "  if ((Test-Path -LiteralPath $targetFile) -and -not (Test-Path -LiteralPath $targetFile -PathType Leaf)) { throw 'The Support-folder acaddoc.lsp path is not a file.' }" stream)
      (write-line "  $sourceHash = (Get-FileHash -LiteralPath $sourceFile -Algorithm SHA256).Hash" stream)
      (write-line "  if ((Test-Path -LiteralPath $targetFile -PathType Leaf) -and ($sourceHash -eq (Get-FileHash -LiteralPath $targetFile -Algorithm SHA256).Hash)) { return 'current' }" stream)
      (write-line "  $newFile = $targetFile + '.new-' + [guid]::NewGuid().ToString('N')" stream)
      (write-line "  $oldFile = $targetFile + '.old-' + [guid]::NewGuid().ToString('N')" stream)
      (write-line "  try {" stream)
      (write-line "    Copy-Item -LiteralPath $sourceFile -Destination $newFile | Out-Null" stream)
      (write-line "    if (Test-Path -LiteralPath $targetFile) { Move-Item -LiteralPath $targetFile -Destination $oldFile | Out-Null }" stream)
      (write-line "    try {" stream)
      (write-line "      Move-Item -LiteralPath $newFile -Destination $targetFile | Out-Null" stream)
      (write-line "    } catch {" stream)
      (write-line "      if (Test-Path -LiteralPath $targetFile) { Remove-Item -LiteralPath $targetFile -Force }" stream)
      (write-line "      if (Test-Path -LiteralPath $oldFile) { Move-Item -LiteralPath $oldFile -Destination $targetFile | Out-Null }" stream)
      (write-line "      throw" stream)
      (write-line "    }" stream)
      (write-line "    if (Test-Path -LiteralPath $oldFile) { Remove-Item -LiteralPath $oldFile -Force }" stream)
      (write-line "    return 'updated'" stream)
      (write-line "  } finally {" stream)
      (write-line "    if (Test-Path -LiteralPath $newFile) { Remove-Item -LiteralPath $newFile -Force -ErrorAction SilentlyContinue }" stream)
      (write-line "  }" stream)
      (write-line "}" stream)
      (write-line "try {" stream)
      (write-line "  New-Item -ItemType Directory -Path $work | Out-Null" stream)
      (write-line "  $archive = Join-Path $work 'repo.zip'" stream)
      (write-line "  $extract = Join-Path $work 'extract'" stream)
      (write-line "  Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/skrones-edge/Edge-Construction-Specialties-AutoLISP/archive/refs/heads/main.zip' -OutFile $archive" stream)
      (write-line "  Expand-Archive -LiteralPath $archive -DestinationPath $extract" stream)
      (write-line "  $source = Join-Path $extract 'Edge-Construction-Specialties-AutoLISP-main'" stream)
      (write-line "  if (-not (Test-Path -LiteralPath $source -PathType Container)) { throw 'The downloaded repository archive has an unexpected layout.' }" stream)
      (write-line "  if (-not (Get-ChildItem -LiteralPath $source -Filter '*.lsp' -Recurse -File)) { throw 'The downloaded repository contains no LISP files.' }" stream)
      (write-line "  $sourceUser = Join-Path $source $userFolder" stream)
      (write-line "  $targetUser = Join-Path $target $userFolder" stream)
      (write-line "  if ((Test-Path -LiteralPath $targetUser) -and -not (Test-Path -LiteralPath $targetUser -PathType Container)) { throw 'The installed user-lisp-routines path is not a directory.' }" stream)
      (write-line "  if ((Test-Path -LiteralPath $target) -and -not (Test-Path -LiteralPath $target -PathType Container)) { throw 'The repository destination exists but is not a directory.' }" stream)
      (write-line "  $sourceRoot = (Get-Item -LiteralPath $source).FullName" stream)
      (write-line "  $sourceFiles = @(Get-ManagedFiles $source | ForEach-Object { $_.FullName.Substring($sourceRoot.Length) + '|' + (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash } | Sort-Object)" stream)
      (write-line "  $targetFiles = @()" stream)
      (write-line "  if (Test-Path -LiteralPath $target -PathType Container) {" stream)
      (write-line "    $targetRoot = (Get-Item -LiteralPath $target).FullName" stream)
      (write-line "    $targetFiles = @(Get-ManagedFiles $target | ForEach-Object { $_.FullName.Substring($targetRoot.Length) + '|' + (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash } | Sort-Object)" stream)
      (write-line "  }" stream)
      (write-line "  if (($sourceFiles.Count -eq $targetFiles.Count) -and -not (Compare-Object $sourceFiles $targetFiles)) {" stream)
      (write-line "    $repoStatus = 'current'" stream)
      (write-line "  } else {" stream)
      (write-line "    $repoStatus = 'updated'" stream)
      (write-line "  }" stream)
      (write-line "  if ($repoStatus -eq 'updated') {" stream)
      (write-line "    if (-not (Test-Path -LiteralPath $target -PathType Container)) { New-Item -ItemType Directory -Path $target -Force | Out-Null }" stream)
      (write-line "    $backup = Join-Path $work 'backup'" stream)
      (write-line "    & robocopy.exe $target $backup /MIR /XD $targetUser /R:2 /W:1 /NFL /NDL /NJH /NJS | Out-Null" stream)
      (write-line "    $backupExit = $LASTEXITCODE" stream)
      (write-line "    if ($backupExit -ge 8) { throw ('Unable to back up managed repository files (robocopy exit code ' + $backupExit + ').') }" stream)
      (write-line "    try {" stream)
      (write-line "      & robocopy.exe $source $target /MIR /XD $sourceUser $targetUser /R:2 /W:1 /NFL /NDL /NJH /NJS | Out-Null" stream)
      (write-line "      $updateExit = $LASTEXITCODE" stream)
      (write-line "      if ($updateExit -ge 8) { throw ('Managed repository update failed (robocopy exit code ' + $updateExit + ').') }" stream)
      (write-line "    } catch {" stream)
      (write-line "      $updateError = $_.Exception.Message" stream)
      (write-line "      $backupUser = Join-Path $backup $userFolder" stream)
      (write-line "      & robocopy.exe $backup $target /MIR /XD $backupUser $targetUser /R:2 /W:1 /NFL /NDL /NJH /NJS | Out-Null" stream)
      (write-line "      $restoreExit = $LASTEXITCODE" stream)
      (write-line "      if ($restoreExit -ge 8) { throw ('Managed update and rollback both failed (robocopy exit code ' + $restoreExit + '). Original error: ' + $updateError) }" stream)
      (write-line "      throw ('Managed update failed; managed files were restored. ' + $updateError)" stream)
      (write-line "    }" stream)
      (write-line "  }" stream)
      (write-line "  if (-not (Test-Path -LiteralPath $targetUser -PathType Container)) {" stream)
      (write-line "    New-Item -ItemType Directory -Path $targetUser -Force | Out-Null" stream)
      (write-line "    $userReadme = Join-Path $sourceUser 'README.md'" stream)
      (write-line "    if (Test-Path -LiteralPath $userReadme -PathType Leaf) { Copy-Item -LiteralPath $userReadme -Destination $targetUser }" stream)
      (write-line "  }" stream)
      (write-line "  try {" stream)
      (write-line "    $bootstrapStatus = Update-Bootstrap" stream)
      (write-line "  } catch {" stream)
      (write-line "    $bootstrapStatus = 'failed'" stream)
      (write-line "    [System.IO.File]::WriteAllText($errorPath, $_.Exception.Message)" stream)
      (write-line "  }" stream)
      (write-line "  [System.IO.File]::WriteAllText($statusPath, ($repoStatus + '|' + $bootstrapStatus))" stream)
      (write-line "} catch {" stream)
      (write-line "  [System.IO.File]::WriteAllText($errorPath, $_.Exception.Message)" stream)
      (write-line "  exit 1" stream)
      (write-line "} finally {" stream)
      (write-line "  if (Test-Path -LiteralPath $work) { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue }" stream)
      (write-line "}" stream)
      (close stream)
      T
    )
    nil
  )
)

(defun ecs:update-repository (target / script-path error-path status-path command shell exit-code stream message status separator repo-status bootstrap-status)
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
        shell (vl-catch-all-apply 'vlax-create-object (list "WScript.Shell")))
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
          (setq separator (if status (vl-string-search "|" status)))
          (if separator
            (setq repo-status (substr status 1 separator)
                  bootstrap-status (substr status (+ separator 2)))
          )
          (if (equal bootstrap-status "failed")
            (progn
              (setq stream (open error-path "r")
                    message (if stream (read-line stream)))
              (if stream (close stream))
              (if message
                (princ (strcat "\nUnable to update the Support-folder acaddoc.lsp: " message))
                (princ "\nUnable to update the Support-folder acaddoc.lsp.")
              )
            )
          )
          (vl-file-delete error-path)
          (vl-file-delete status-path)
          (cond
            ((and (equal repo-status "updated")
                  (or (equal bootstrap-status "updated")
                      (equal bootstrap-status "current")))
              (list 'updated (if (equal bootstrap-status "updated") 'updated 'current))
            )
            ((and (equal repo-status "current")
                  (or (equal bootstrap-status "updated")
                      (equal bootstrap-status "current")))
              (list 'current (if (equal bootstrap-status "updated") 'updated 'current))
            )
            ((and (or (equal repo-status "updated") (equal repo-status "current"))
                  (equal bootstrap-status "failed"))
              (list (if (equal repo-status "updated") 'updated 'current) 'failed)
            )
            (T
              (princ "\nRepository updater finished without a status result.")
              nil
            )
          )
        )
        (progn
          (setq stream (open error-path "r")
                message (if stream (read-line stream)))
          (if stream (close stream))
          (if message
            (princ (strcat "\nRepository update failed: " message))
            (princ "\nRepository update failed. Check network access, PowerShell availability, and folder permissions.")
          )
          (vl-file-delete error-path)
          (vl-file-delete status-path)
          nil
        )
      )
    )
  )
)

(defun ecs:load-lisp-file (path / result)
  (setq result (vl-catch-all-apply 'load (list path)))
  (if (vl-catch-all-error-p result)
    (progn
      (setq *ecs-load-failed* (1+ *ecs-load-failed*))
      (princ
        (strcat "\nFailed to load " (vl-filename-nondirectory path) ": "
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
             (/= (strcase path) (strcase excluded-directory)))
      (ecs:load-lisp-tree path excluded-directory)
    )
  )
)

(defun ecs:load-repository (directory / user-directory user-acaddoc result)
  (setq user-directory (strcat directory "\\user-lisp-routines")
        user-acaddoc (strcat user-directory "\\acaddoc.lsp")
        *ecs-load-count* 0
        *ecs-load-failed* 0)
  (if (ecs:trust-repository directory)
    (progn
      (ecs:load-lisp-tree directory user-directory)
      (setq result (vl-catch-all-apply 'c:ECSETVARS nil))
      (if (vl-catch-all-error-p result)
        (progn
          (setq *ecs-load-failed* (1+ *ecs-load-failed*))
          (princ (strcat "\nUnable to run ECSETVARS: " (vl-catch-all-error-message result)))
        )
      )
      (if (vl-file-systime user-acaddoc)
        (ecs:load-lisp-file user-acaddoc)
      )
    )
    (progn
      (setq *ecs-load-failed* (1+ *ecs-load-failed*))
      (princ "\nStartup LISP files were not loaded because TRUSTEDPATHS could not be updated.")
    )
  )
  (princ
    (strcat "\nLoaded " (itoa *ecs-load-count*)
            " repository/custom startup file(s); "
            (itoa *ecs-load-failed*) " failed.")
  )
)

(defun ecs:run-updated-bootstrap (bootstrap-path / result)
  (setq *ecs-bootstrap-handoff* T
        result (vl-catch-all-apply 'load (list bootstrap-path)))
  (if (vl-catch-all-error-p result)
    (progn
      (setq *ecs-bootstrap-handoff* nil)
      (princ
        (strcat "\nUnable to run the updated bootstrap on this drawing: "
                (vl-catch-all-error-message result))
      )
      nil
    )
    T
  )
)

(defun ecs:update-and-load (/ support-path repository-path update-status)
  (setq support-path (ecs:support-directory))
  (if (not support-path)
    (princ "\nCould not resolve the Support folder containing this acaddoc.lsp.")
    (progn
      (setq repository-path
        (strcat support-path "\\Edge-Construction-Specialties-AutoLISP"))
      (if *ecs-bootstrap-handoff*
        (progn
          (setq *ecs-bootstrap-handoff* nil)
          (princ "\nRunning the updated bootstrap for this drawing.")
          (if (vl-file-directory-p repository-path)
            (ecs:load-repository repository-path)
            (princ "\nThe repository folder is unavailable; no LISP files were loaded.")
          )
        )
        (progn
          (princ "\nChecking for repository updates...")
          (setq update-status (ecs:update-repository repository-path))
          (cond
            ((and update-status (eq (car update-status) 'updated))
              (princ (strcat "\nRepository updates installed to: " repository-path))
            )
            ((and update-status (eq (car update-status) 'current))
              (princ "\nNo updates found; the installed copy is current.")
            )
          )
          (cond
            ((and update-status (eq (cadr update-status) 'updated))
              (princ "\nThe Support-folder acaddoc.lsp was updated; running it for this drawing.")
            )
            ((and update-status (eq (cadr update-status) 'failed))
              (princ "\nRunning the repository bootstrap for this drawing; the Support-folder copy could not be updated.")
            )
          )
          (if (vl-file-directory-p repository-path)
            (progn
              (if (and update-status
                       (member (cadr update-status) '(updated failed)))
                (if (not
                      (ecs:run-updated-bootstrap
                        (if (eq (cadr update-status) 'updated)
                          (strcat support-path "\\acaddoc.lsp")
                          (strcat repository-path "\\auto-run\\acaddoc.lsp")
                        )
                      )
                    )
                  (ecs:load-repository repository-path)
                )
                (progn
                  (if (not update-status)
                    (princ "\nLoading the previously installed repository copy.")
                  )
                  (ecs:load-repository repository-path)
                )
              )
            )
            (princ "\nThe repository folder is unavailable; no LISP files were loaded.")
          )
        )
      )
    )
  )
  (princ)
)

(if (not (boundp '*ecs-bootstrap-handoff*))
  (setq *ecs-bootstrap-handoff* nil)
)

(ecs:update-and-load)
