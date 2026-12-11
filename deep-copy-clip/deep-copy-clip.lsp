;; Deep copy/paste between layouts in the current drawing.
;; DCC stores selected objects in memory; DPC deep-clones them into a layout.

(vl-load-com)

(defun dcc:find-layout (name / layout match)
  (foreach layout (layoutlist)
    (if (= (strcase layout) (strcase name))
      (setq match layout)
    )
  )
  match
)

(defun dcc:make-object-array (objects / array)
  (setq array
    (vlax-make-safearray vlax-vbObject (cons 0 (1- (length objects))))
  )
  (vlax-safearray-fill array objects)
  (vlax-make-variant array)
)

(defun dcc:get-paste-destination (current-layout
                                  / target-layout answer done layout-input
                                    layout-match)
  (setq target-layout current-layout
        done nil)
  (while (not done)
    (initget "Layout")
    (setq answer
      (getpoint "\nSpecify paste insertion point or [Layout]: ")
    )
    (cond
      ((and (= (type answer) 'STR)
            (= (strcase answer) "LAYOUT"))
        (setq layout-input (getstring T "\nDestination layout: "))
        (if (setq layout-match (dcc:find-layout layout-input))
          (progn
            (setq target-layout layout-match)
            (setvar "CTAB" target-layout)
            (if (and (/= (strcase target-layout) "MODEL")
                     (= (getvar "MSPACE") 1))
              (setvar "MSPACE" 0)
            )
          )
          (princ "\nLayout not found; keeping the current layout.")
        )
      )
      (T
        (setq done T)
      )
    )
  )
  (if answer
    (list target-layout answer)
  )
)

(defun c:dcc (/ *error* ss index objects base-point doc)
  (defun *error* (message)
    (if (and message
             (not (wcmatch (strcase message) "*BREAK*,*CANCEL*,*EXIT*")))
      (princ (strcat "\nDCC error: " message))
    )
    (princ)
  )

  (if (and (/= (strcase (getvar "CTAB")) "MODEL")
           (= (getvar "MSPACE") 1))
    (princ "\nSwitch to paper space before running DCC.")
    (progn
      (princ "\nSelect objects to copy: ")
      (if (setq ss (ssget))
        (if (setq base-point (getpoint "\nSpecify copy base point: "))
          (progn
            (setq index 0
                  objects nil)
            (repeat (sslength ss)
              (setq objects
                (cons (vlax-ename->vla-object (ssname ss index)) objects)
                index (1+ index)
              )
            )
            (setq objects (reverse objects)
                  doc (vla-get-ActiveDocument (vlax-get-acad-object))
                  *dcc-clip*
                    (list (strcase (vla-get-Name doc))
                          (trans base-point 1 0)
                          objects
                    )
            )
            (princ
              (strcat "\n"
                      (itoa (length objects))
                      " object(s) copied. Run DPC to paste to a layout."
              )
            )
          )
          (princ "\nDCC cancelled.")
        )
        (princ "\nNo objects selected.")
      )
    )
  )
  (princ)
)

(defun c:dpc (/ *error* doc old-layout destination target-layout
                target-space objects copied insertion-point field-set
                copied-object ename)
  (defun *error* (message)
    (if (and old-layout (/= (getvar "CTAB") old-layout))
      (setvar "CTAB" old-layout)
    )
    (if (and message
             (not (wcmatch (strcase message) "*BREAK*,*CANCEL*,*EXIT*")))
      (princ (strcat "\nDPC error: " message))
    )
    (princ)
  )

  (cond
    ((and (/= (strcase (getvar "CTAB")) "MODEL")
          (= (getvar "MSPACE") 1))
      (princ "\nSwitch to paper space before running DPC.")
    )
    ((not *dcc-clip*)
      (princ "\nNothing to paste. Run DCC first.")
    )
    (T
      (setq doc (vla-get-ActiveDocument (vlax-get-acad-object))
            old-layout (getvar "CTAB"))
      (if (/= (car *dcc-clip*) (strcase (vla-get-Name doc)))
        (princ "\nThe DCC selection belongs to a different drawing.")
        (progn
          (setq destination (dcc:get-paste-destination old-layout))
          (if destination
            (progn
              (setq target-layout (car destination)
                    insertion-point (cadr destination)
                    objects (caddr *dcc-clip*)
                    target-space
                      (vla-get-Block
                        (vla-Item (vla-get-Layouts doc) target-layout))
                    copied
                      (vlax-safearray->list
                        (vlax-variant-value
                          (vla-CopyObjects doc
                            (dcc:make-object-array objects)
                            target-space
                          )
                        )
                      )
              )
              (foreach copied-object copied
                (vla-Move copied-object
                  (vlax-3d-point (cadr *dcc-clip*))
                  (vlax-3d-point (trans insertion-point 1 0))
                )
              )
              (setq field-set (ssadd))
              (foreach copied-object copied
                (if (setq ename (handent
                                  (vla-get-Handle copied-object)))
                  (ssadd ename field-set)
                )
              )
              (if (> (sslength field-set) 0)
                (command "_.UPDATEFIELD" field-set "")
              )
              (vla-Regen doc acActiveViewport)
              (princ
                (strcat "\n"
                        (itoa (length copied))
                        " object(s) pasted to layout "
                        target-layout
                        "."
                )
              )
            )
            (progn
              (setvar "CTAB" old-layout)
              (princ "\nDPC cancelled.")
            )
          )
        )
      )
    )
  )
  (princ)
)

(princ "\nDeep copy/paste loaded. Use DCC to copy and DPC to paste.")
(princ)
