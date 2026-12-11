(vl-load-com)

;; Return T when an entity has a field dictionary and a text value displaying
;; AutoCAD's field-evaluation failure marker.
(defun cp:broken-field-p (ename / data extension field-dictionary pair found)
  (setq data (entget ename)
        extension (cdr (assoc 360 data)))
  (if (and extension
           (setq field-dictionary (dictsearch extension "ACAD_FIELD")))
    (while (and data (not found))
      (setq pair (car data))
      (if (and (member (car pair) '(1 3))
               (= (type (cdr pair)) 'STR)
               (vl-string-search "####" (cdr pair)))
        (setq found T))
      (setq data (cdr data)))
  )
  found
)

;; Attribute references are sequence entities; add their owning insert instead.
(defun cp:insert-has-broken-attribute-p (insert / data next next-data found done)
  (setq data (entget insert))
  (if (= 1 (cdr (assoc 66 data)))
    (progn
      (setq next (entnext insert))
      (while (and next (not done))
        (setq next-data (entget next))
        (cond
          ((= "SEQEND" (cdr (assoc 0 next-data)))
            (setq done T))
          ((and (= "ATTRIB" (cdr (assoc 0 next-data)))
                (cp:broken-field-p next))
            (setq found T))
        )
        (setq next (entnext next))
      )
    )
  )
  found
)

(defun cp:find-broken-fields (/ all index ename data found-set)
  (setq found-set (ssadd)
        all (ssget "_X")
        index 0)
  (if all
    (repeat (sslength all)
      (setq ename (ssname all index)
            data (entget ename))
      (if (and (/= "ATTRIB" (cdr (assoc 0 data)))
               (or (cp:broken-field-p ename)
                   (and (= "INSERT" (cdr (assoc 0 data)))
                        (cp:insert-has-broken-attribute-p ename))))
        (ssadd ename found-set))
      (setq index (1+ index))
    )
  )
  found-set
)

(defun cp:find-group (groups name / group match)
  (vlax-for group groups
    (if (= (strcase (vla-get-Name group)) (strcase name))
      (setq match group))
  )
  match
)

;; BRKLINKS is reserved for this routine; refresh it so it contains only the
;; current run's broken-field objects.
(defun cp:replace-brklinks-group (doc selection / groups group count index objects array)
  (setq groups (vla-get-Groups doc)
        group (cp:find-group groups "BRKLINKS"))
  (if group
    (vla-Delete group))
  (if (> (sslength selection) 0)
    (progn
      (setq group (vla-Add groups "BRKLINKS")
            count (sslength selection)
            index 0
            objects '())
      (repeat count
        (setq objects
          (cons (vlax-ename->vla-object (ssname selection index)) objects)
              index (1+ index))
      )
      (setq objects (reverse objects)
            array (vlax-make-safearray vlax-vbObject (cons 0 (1- count))))
      (vlax-safearray-fill array objects)
      (vla-AppendItems group (vlax-make-variant array))
    )
  )
  (sslength selection)
)

(defun c:CHECKPLOT (/ *error* answer doc broken-count broken-set)
  (defun *error* (message)
    (if (and message
             (not (wcmatch (strcase message) "*BREAK*,*CANCEL*,*EXIT*")))
      (princ (strcat "\nCHECKPLOT error: " message)))
    (princ)
  )

  (initget "Yes No")
  (setq answer (getkword "\nRun spelling check? [Yes/No] <No>: "))
  (if (= answer "Yes")
    (command "_.SPELL"))

  (setq doc (vla-get-ActiveDocument (vlax-get-acad-object))
        broken-set (cp:find-broken-fields)
        broken-count (cp:replace-brklinks-group doc broken-set))
  (if (> broken-count 0)
    (progn
      (sssetfirst nil broken-set)
      (princ
        (strcat
          "\nBroken field expresions found and added to selection set BRKLINKS"
          "\nObjects found: "
          (itoa broken-count)
          "."
          "\nRun UPDATEFIELD and press Enter to reevaluate the highlighted objects."
        )
      )
    )
    (progn
      (sssetfirst nil nil)
      (princ "\nNo broken field expressions found.")
    )
  )
  (princ)
)

(princ "\nCHECKPLOT loaded. Type CHECKPLOT to check spelling and broken fields.")
(princ)