(vl-load-com)

(defun fr:refresh-layouts (layouts passes / layout)
  (repeat passes
    (foreach layout layouts
      (setq fr-stage (strcat "refreshing layout " layout))
      (setvar "CTAB" layout)
      (command "_.REGENALL")
      (command "_.UPDATEFIELD" "_ALL" "")
    )
  )
)

(defun c:FIELDREFRESH (/ *error* old-layout max-depth passes fr-stage)
  (defun *error* (message)
    (if old-layout
      (setvar "CTAB" old-layout))
    (if (and message
             (not (wcmatch (strcase message) "*BREAK*,*CANCEL*,*EXIT*")))
      (princ
        (strcat "\nFIELDREFRESH failed during "
                (if fr-stage fr-stage "initialization")
                ": "
                message)))
    (princ)
  )

  (setq old-layout (getvar "CTAB")
        fr-stage "requesting refresh depth")
  (initget 4)
  (setq max-depth
    (getint "\nMaximum linked-field depth <5>: "))
  (if (null max-depth)
    (setq max-depth 5))
  (setq passes (1+ max-depth))
  (fr:refresh-layouts (layoutlist) passes)
  (setvar "CTAB" old-layout)
  (princ
    (strcat
      "\nFIELDREFRESH completed "
      (itoa passes)
      " refresh pass(es) using linked-field depth "
      (itoa max-depth)
      "."))
  (princ)
)

(princ "\nFIELDREFRESH loaded. Type FIELDREFRESH to refresh linked fields.")
(princ)
