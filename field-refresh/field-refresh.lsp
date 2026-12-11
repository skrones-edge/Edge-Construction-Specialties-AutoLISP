(vl-load-com)

(defun fr:refresh-layouts (layouts passes / layout objects)
  (repeat passes
    (foreach layout layouts
      (setq fr-stage (strcat "regenerating layout " layout))
      (setvar "CTAB" layout)
      (command-s "_.REGENALL")
      (setq fr-stage (strcat "selecting objects on layout " layout)
            objects (ssget "_X" (list (cons 410 layout))))
      (if objects
        (progn
          (setq fr-stage (strcat "updating fields on layout " layout))
          (command-s "_.UPDATEFIELD" objects "")
        )
      )
    )
  )
)

(defun fr:regen-layouts (doc layouts / layout)
  (foreach layout layouts
    (setq fr-stage (strcat "regenerating layout " layout))
    (setvar "CTAB" layout)
    (vla-Regen doc acAllViewports)
  )
)

(defun fr:run-refresh (max-depth / old-layout result)
  (setq old-layout (getvar "CTAB")
        fr-stage "refreshing layouts"
        result
          (vl-catch-all-apply
            'fr:refresh-layouts
            (list (layoutlist) (1+ max-depth))))
  (setvar "CTAB" old-layout)
  (if (vl-catch-all-error-p result)
    (progn
      (princ
        (strcat
          "\nFIELDREFRESH failed during "
          fr-stage
          ": "
          (vl-catch-all-error-message result)))
      nil)
    (progn
      (princ
        (strcat
          "\nFIELDREFRESH completed "
          (itoa (1+ max-depth))
          " refresh pass(es) using linked-field depth "
          (itoa max-depth)
          "."))
      T))
)

(defun fr:command-name (command-info / name)
  (setq name
    (if (= (type command-info) 'LIST)
      (car command-info)
      command-info))
  (if (= (type name) 'STR)
    (strcase (vl-string-left-trim "._-" name)))
)

(defun fr:prepare-plot-publish (/ doc old-layout result)
  (setq old-layout (getvar "CTAB")
        fr:*saved-fieldeval* (getvar "FIELDEVAL")
        doc (vla-get-ActiveDocument (vlax-get-acad-object))
        fr-stage "regenerating layouts")
  (setvar "FIELDEVAL" 31)
  (setq result
    (vl-catch-all-apply
      'fr:regen-layouts
      (list doc (layoutlist))))
  (setvar "CTAB" old-layout)
  (if (vl-catch-all-error-p result)
    (progn
      (setvar "FIELDEVAL" fr:*saved-fieldeval*)
      (setq fr:*saved-fieldeval* nil)
      (princ
        (strcat
          "\nAutomatic FIELDREFRESH failed during "
          fr-stage
          ": "
          (vl-catch-all-error-message result)))
      nil)
    (progn
      (princ
        "\nAutomatic FIELDREFRESH regenerated all layouts; field evaluation remains enabled through plotting.")
      T))
)

(defun fr:before-plot-or-publish (reactor command-info / name result)
  (setq name (fr:command-name command-info))
  (if (and (member name '("PLOT" "PUBLISH"))
           (null fr:*active-command*))
    (progn
      (setq fr:*active-command* name
            result (vl-catch-all-apply 'fr:prepare-plot-publish '()))
      (if (vl-catch-all-error-p result)
        (princ
          (strcat
            "\nAutomatic FIELDREFRESH failed: "
            (vl-catch-all-error-message result))))
    )
  )
)

(defun fr:after-plot-or-publish (reactor command-info / name)
  (setq name (fr:command-name command-info))
  (if (and fr:*active-command*
           (= name fr:*active-command*))
    (progn
      (if (numberp fr:*saved-fieldeval*)
        (setvar "FIELDEVAL" fr:*saved-fieldeval*))
      (setq fr:*saved-fieldeval* nil
            fr:*active-command* nil)))
)

(defun c:FIELDREFRESH ()
  (fr:run-refresh 5)
  (princ)
)

(defun c:-FIELDREFRESH (/ max-depth)
  (initget 4)
  (setq max-depth
    (getint "\nMaximum linked-field depth <5>: "))
  (if (null max-depth)
    (setq max-depth 5))
  (fr:run-refresh max-depth)
  (princ)
)

(defun c:FR ()
  (c:FIELDREFRESH)
)

(if fr:*command-reactor*
  (vlr-remove fr:*command-reactor*))
(setq fr:*active-command* nil
      fr:*saved-fieldeval* nil
      fr:*command-reactor*
        (vlr-command-reactor
          nil
          '((:vlr-commandWillStart . fr:before-plot-or-publish)
            (:vlr-commandEnded . fr:after-plot-or-publish)
            (:vlr-commandCancelled . fr:after-plot-or-publish)
            (:vlr-commandFailed . fr:after-plot-or-publish))))

(princ
  "\nFIELDREFRESH loaded. Type FIELDREFRESH or FR for depth 5, or -FIELDREFRESH to choose a depth.")
(princ)
