(vl-load-com)

(defun vsl:scale-attribute (ename / obj attrs attr found)
	(setq obj (vlax-ename->vla-object ename))
	(if (= :vlax-true (vla-get-HasAttributes obj))
		(progn
			(setq attrs (vlax-safearray->list
							(vlax-variant-value (vla-GetAttributes obj))))
			(foreach attr attrs
				(if (= (strcase (vla-get-TagString attr)) "SCALE")
					(setq found attr))))
	found))

(defun vsl:select-tag (/ selection ename attr result)
	(while (and (null result)
				(setq selection (entsel "\nSelect view tag block: ")))
		(setq ename (car selection))
		(if (and (= "INSERT" (cdr (assoc 0 (entget ename))))
				 (setq attr (vsl:scale-attribute ename)))
			(setq result attr)
			(princ "\nSelect a block reference with a SCALE attribute.")))
	result)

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
					(if (not (vlax-property-available-p viewport 'CustomScale))
						(error "The selected viewport does not expose CustomScale."))
					(setq doc (vla-get-ActiveDocument (vlax-get-acad-object))
						  utility (vla-get-Utility doc)
						  object-id (vla-GetObjectIdString utility viewport :vlax-false)
						  field-code
							(strcat "%<\\AcObjProp Object(%<\\_ObjId "
									object-id ">%).CustomScale>%"))
					(vla-put-TextString tag-attribute field-code)
					(vla-Update tag-attribute)
					(princ "\nSCALE attribute linked to the selected viewport's CustomScale.")))))
	(princ))

(defun c:VTL (/ result)
	(setq result (vl-catch-all-apply 'vsl:link-scale '()))
	(if (vl-catch-all-error-p result)
		(princ (strcat "\nVTL failed: "
					   (vl-catch-all-error-message result))))
	(princ))

(princ "\nVTAG scale link loaded. Type VTL to link a view tag to a viewport scale.")
(princ)
