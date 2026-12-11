(vl-load-com)

(defun l2l:get-owner (obj doc)
  (if (vlax-method-applicable-p obj 'OwnerID32)
    (vla-ObjectIDToObject32 doc (vla-get-OwnerID32 obj))
    (vla-ObjectIDToObject doc (vla-get-OwnerID obj))
  )
)

(defun l2l:get-layout (obj doc / owner)
  (while
    (and obj
      (not
        (and
          (vlax-property-available-p obj 'IsLayout)
          (= :vlax-true (vla-get-IsLayout obj))
        )
      )
    )
    (setq owner (l2l:get-owner obj doc))
    (setq obj owner)
  )
  (if
    (and obj
      (vlax-property-available-p obj 'IsLayout)
      (= :vlax-true (vla-get-IsLayout obj))
    )
    (vla-get-Layout obj)
  )
)

(defun l2l:object-id (obj doc / utility)
  (setq utility (vla-get-Utility doc))
  (if (vlax-method-applicable-p utility 'GetObjectIDString)
    (vla-GetObjectIDString utility obj :vlax-false)
    (itoa (vla-get-ObjectID obj))
  )
)

(defun l2l:copy-to-clipboard (text / html window clipboard result)
  (setq html (vlax-create-object "htmlfile")
        window (vlax-get-property html 'ParentWindow)
        clipboard (vlax-get-property window 'ClipboardData)
        result (vlax-invoke-method clipboard 'SetData "Text" text)
  )
  (vlax-release-object clipboard)
  (vlax-release-object window)
  (vlax-release-object html)
  result
)

(defun l2l:run (/ doc selection entity object layout field result)
  (setq doc (vla-get-ActiveDocument (vlax-get-acad-object)))
  (while
    (progn
      (setvar "ERRNO" 0)
      (setq selection (nentsel "\nSelect an attribute or text on the target layout: "))
      (cond
        ((= 7 (getvar "ERRNO"))
          (princ "\nMissed, try again.")
          T
        )
        ((null selection) nil)
        ((or
           (> (length selection) 2)
           (not
             (member
               (cdr (assoc 0 (entget (setq entity (car selection)))))
               '("ATTRIB" "TEXT" "MTEXT")
             )
           )
         )
          (princ "\nSelect a non-nested attribute, text, or mtext object.")
          T
        )
      )
    )
  )
  (if selection
    (progn
      (setq object (vlax-ename->vla-object entity)
            layout (l2l:get-layout object doc))
      (if (null layout)
        (princ "\nCould not determine the selected object's layout.")
        (progn
          (setq field
            (strcat
              "%<\\AcObjProp Object(%<\\_ObjId "
              (l2l:object-id layout doc)
              ">%).Name>%"
            )
            result (l2l:copy-to-clipboard field)
          )
          (if result
            (princ
              (strcat "\nLayout field copied to the clipboard: " field)
            )
            (princ "\nClipboard copy failed.")
          )
        )
      )
    )
  )
)

(defun c:l2l (/ result)
  (setq result (vl-catch-all-apply 'l2l:run '()))
  (if (vl-catch-all-error-p result)
    (princ (strcat "\nL2L failed: " (vl-catch-all-error-message result)))
  )
  (princ)
)

(princ "\nL2L loaded. Type L2L to copy a layout-name field expression.")
(princ)