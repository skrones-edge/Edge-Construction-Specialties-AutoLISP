(vl-load-com)

(defun vsl:scale-attribute (ename / attr-ename attr-data tag found)
	(setq attr-ename (entnext ename))
	(while (and attr-ename
				(not found)
				(setq attr-data (entget attr-ename))
				(= "ATTRIB" (cdr (assoc 0 attr-data))))
		(setq tag (cdr (assoc 2 attr-data)))
		(if (and tag (= "SCALE" (strcase tag)))
			(setq found (vlax-ename->vla-object attr-ename))
			(setq attr-ename (entnext attr-ename))))
	found)

(defun vsl:select-tag (/ selection ename ed candidate candidates attr result)
	(while (and (null result)
				(setq selection
					(nentsel "\nSelect view tag block or one of its contents: ")))
		(setq ename (car selection)
			  ed (entget ename)
			  candidates '())
		(cond
			((= "INSERT" (cdr (assoc 0 ed)))
				(setq candidates (cons ename candidates)))
			((= "ATTRIB" (cdr (assoc 0 ed)))
				(setq candidate (cdr (assoc 330 ed)))
				(if (and candidate
						 (= "INSERT" (cdr (assoc 0 (entget candidate)))))
					(setq candidates (cons candidate candidates)))))
		(foreach candidate (cadddr selection)
			(if (= "INSERT" (cdr (assoc 0 (entget candidate))))
				(setq candidates (append candidates (list candidate)))))
		(while (and candidates (null result))
			(setq candidate (car candidates)
				  candidates (cdr candidates))
			(if (setq attr (vsl:scale-attribute candidate))
				(setq result attr)))
		(if (null result)
			(princ "\nNo attribute tagged SCALE was found on the selected block or its nested blocks."))
	result))

(defun vsl:select-viewport (/ selection ename ed result)
	(while (and (null result)
				(setq selection (entsel "\nSelect floating viewport: ")))
		(setq ename (car selection)
			  ed (entget ename))
		(if (and (= "VIEWPORT" (cdr (assoc 0 ed)))
				 (assoc 69 ed)
				 (> (cdr (assoc 69 ed)) 1))
			(setq result (vlax-ename->vla-object ename))
			(princ "\nSelect a floating paper-space viewport.")))
	result)

(defun vsl:link-scale (/ doc utility tag-attribute viewport object-id field-code)
	(setq tag-attribute (vsl:select-tag))
	(if tag-attribute
		(progn
			(setq viewport (vsl:select-viewport))
			(if viewport
				(progn
					(setq doc (vla-get-ActiveDocument (vlax-get-acad-object))
						  utility (vla-get-Utility doc)
						  object-id (vla-GetObjectIdString utility viewport :vlax-false)
						  field-code
							(strcat "%<\\AcObjProp Object(%<\\_ObjId "
									object-id ">%).StandardScale2 \\f \"%en0\">%"))
					(vla-put-TextString tag-attribute field-code)
					(vla-Update tag-attribute)
					(princ "\nSCALE attribute linked to the selected viewport's formatted StandardScale.")))))
	(princ))

(defun c:VTL (/ result)
	(setq result (vl-catch-all-apply 'vsl:link-scale '()))
	(if (vl-catch-all-error-p result)
		(princ (strcat "\nVTL failed: "
					   (vl-catch-all-error-message result))))
	(princ))

(princ "\nVTAG scale link loaded. Type VTL to link a view tag to a viewport scale.")
(princ)
