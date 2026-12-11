(vl-load-com)

(defun fr:entity-list (/ selection index ename data next next-data done entities)
  (setq selection (ssget "_X")
        index 0
        entities '())
  (if selection
    (repeat (sslength selection)
      (setq ename (ssname selection index)
            data (entget ename)
            entities (cons ename entities)
            index (1+ index))
      (if (= 1 (cdr (assoc 66 data)))
        (progn
          (setq next (entnext ename)
                done nil)
          (while (and next (not done))
            (setq next-data (entget next))
            (if (= "SEQEND" (cdr (assoc 0 next-data)))
              (setq done T)
              (if (= "ATTRIB" (cdr (assoc 0 next-data)))
                (setq entities (cons next entities))))
            (setq next (entnext next))
          )
        )
      )
    )
  )
  entities
)

(defun fr:object-id (ename utility / object)
  (setq object (vlax-ename->vla-object ename))
  (if (vlax-method-applicable-p utility 'GetObjectIDString)
    (vla-GetObjectIDString utility object :vlax-false)
    (itoa (vla-get-ObjectID object))
  )
)

(defun fr:object-map (entities utility / ename result)
  (foreach ename entities
    (setq result
      (cons (cons (strcase (fr:object-id ename utility)) ename) result))
  )
  result
)

(defun fr:field-codes (ename / data extension field-dictionary entry field field-data code codes pair)
  (setq data (entget ename)
        extension (cdr (assoc 360 data)))
  (if (and extension
           (setq field-dictionary (dictsearch extension "ACAD_FIELD")))
    (progn
      (setq field-dictionary
        (or (cdr (assoc 350 field-dictionary))
            (cdr (assoc 360 field-dictionary))))
      (if field-dictionary
        (progn
          (setq entry (dictnext field-dictionary T))
          (while entry
            (setq field
              (or (cdr (assoc 350 entry))
                  (cdr (assoc 360 entry))))
            (if field
              (progn
                (setq field-data (entget field)
                      code (cdr (assoc 2 field-data)))
                (if (= (type code) 'STR)
                  (setq codes (cons code codes)))
                (foreach pair field-data
                  (if (and (= 3 (car pair))
                           (= (type (cdr pair)) 'STR))
                    (setq codes (cons (cdr pair) codes))))
              )
            )
            (setq entry (dictnext field-dictionary))
          )
        )
      )
    )
  )
  codes
)

(defun fr:linked-object-ids (code / upper position start end character ids)
  (setq upper (strcase code)
        position 0)
  (while (setq position (vl-string-search "_OBJID " upper position))
    (setq start (+ position 7)
          end start)
    (while
      (and (< end (strlen upper))
           (setq character (substr upper (1+ end) 1))
           (<= 48 (ascii character) 57))
      (setq end (1+ end))
    )
    (if (> end start)
      (setq ids (cons (substr upper (1+ start) (- end start)) ids)))
    (setq position (max (1+ position) end))
  )
  ids
)

(defun fr:inline-depth (code / position depth maximum)
  (setq position 0
        depth 0
        maximum 0)
  (while (< position (strlen code))
    (cond
      ((= "%<" (substr code (1+ position) 2))
        (setq depth (1+ depth)
              maximum (max maximum depth)
              position (+ position 2)))
      ((= ">%" (substr code (1+ position) 2))
        (setq depth (max 0 (1- depth))
              position (+ position 2)))
      (T
        (setq position (1+ position)))
    )
  )
  maximum
)

(defun fr:entity-depth (ename object-map path / codes local-depth code ids id target)
  (if (member ename path)
    0
    (progn
      (setq codes (fr:field-codes ename))
      (if (null codes)
        0
        (progn
          (setq local-depth 1)
          (foreach code codes
            (setq local-depth (max local-depth (fr:inline-depth code)))
            (foreach id (fr:linked-object-ids code)
              (if (setq target (cdr (assoc id object-map)))
                (setq local-depth
                  (max local-depth
                    (+ 1
                       (fr:entity-depth
                         target object-map (cons ename path)))))))
          )
          local-depth
        )
      )
    )
  )
)

(defun fr:maximum-depth (entities object-map / ename maximum)
  (setq maximum 0)
  (foreach ename entities
    (setq maximum
      (max maximum (fr:entity-depth ename object-map '())))
  )
  maximum
)

(defun fr:refresh-layouts (layouts passes / layout)
  (repeat passes
    (foreach layout layouts
      (setvar "CTAB" layout)
      (command "_.REGENALL")
      (command "_.UPDATEFIELD" "_ALL" "")
    )
  )
)

(defun c:FIELDREFRESH (/ *error* old-layout doc utility entities object-map max-depth passes)
  (defun *error* (message)
    (if old-layout
      (setvar "CTAB" old-layout))
    (if (and message
             (not (wcmatch (strcase message) "*BREAK*,*CANCEL*,*EXIT*")))
      (princ (strcat "\nFIELDREFRESH failed: " message)))
    (princ)
  )

  (setq old-layout (getvar "CTAB")
        doc (vla-get-ActiveDocument (vlax-get-acad-object))
        utility (vla-get-Utility doc)
        entities (fr:entity-list)
        object-map (fr:object-map entities utility)
        max-depth (fr:maximum-depth entities object-map)
        passes (1+ max-depth))
  (fr:refresh-layouts (layoutlist) passes)
  (setvar "CTAB" old-layout)
  (princ
    (strcat
      "\nFIELDREFRESH completed "
      (itoa passes)
      " refresh pass(es); maximum linked-field depth: "
      (itoa max-depth)
      "."))
  (princ)
)

(princ "\nFIELDREFRESH loaded. Type FIELDREFRESH to refresh linked fields.")
(princ)
