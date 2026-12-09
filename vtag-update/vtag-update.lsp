;; VTAGUPDATE AutoLISP routine
;;
;; For every paper-space layout, this routine:
;;   1. Finds the PAGE attribute on that layout's PAGE LINK block.
;;   2. Calculates each enabled viewport's rectangular model-space bounds.
;;   3. Finds model-space EDGE TAG BLOCK references whose extents overlap
;;      those viewport bounds.
;;   4. Sets each matching reference's PAGE attribute to a field that reads
;;      the PAGE attribute on the layout's PAGE LINK block.
;;
;; Run the command VTAGUPDATE after loading this file with APPLOAD.

(vl-load-com)

;; Locate the PAGE attribute on the PAGE LINK insert assigned to a layout, and
;; return its 64-bit decimal ObjectID string for use in an AutoCAD field.
(defun vtu:get-page-link-id (layout-name / doc utility ss i j ename ed obj attrs attr found)
	(setq doc (vla-get-ActiveDocument (vlax-get-acad-object))
		  utility (vla-get-Utility doc))
	(setq ss (ssget "_X" (list '(0 . "INSERT") (cons 410 layout-name)))
		  i 0)
	(while (and ss (< i (sslength ss)) (not found))
		(setq ename (ssname ss i)
			  ed (entget ename))
		(if (and (cdr (assoc 2 ed))
				 (= (strcase (cdr (assoc 2 ed))) "PAGE LINK"))
			(progn
				(setq obj (vlax-ename->vla-object ename))
				(if (= :vlax-true (vla-get-HasAttributes obj))
					(progn
						(setq attrs (vlax-safearray->list
										(vlax-variant-value (vla-GetAttributes obj)))
							  j 0)
						(while (and (< j (length attrs)) (not found))
							(setq attr (nth j attrs))
							(if (= (strcase (vla-get-TagString attr)) "PAGE")
								(setq found
									(vla-GetObjectIdString utility attr :vlax-false)))
							(setq j (1+ j)))))))
		(setq i (1+ i)))
	found)

;; Return the scalar product of two 3D vectors.
(defun vtu:dot (a b)
	(+ (* (car a) (car b))
	   (* (cadr a) (cadr b))
	   (* (caddr a) (caddr b))))

;; Return the cross product of two 3D vectors.
(defun vtu:cross (a b)
	(list
		(- (* (cadr a) (caddr b)) (* (caddr a) (cadr b)))
		(- (* (caddr a) (car b)) (* (car a) (caddr b)))
		(- (* (car a) (cadr b)) (* (cadr a) (car b)))))

;; Normalize a vector; return nil when its length is effectively zero.
(defun vtu:unit (v / len)
	(setq len (sqrt (vtu:dot v v)))
	(if (> len 1e-12)
		(mapcar '(lambda (n) (/ n len)) v)))

;; Convert an XY point in the viewport's DCS plane into a WCS point.
(defun vtu:dcs-to-wcs (origin x y x-axis y-axis)
	(mapcar '+
		origin
		(mapcar '+
			(mapcar '(lambda (n) (* x n)) x-axis)
			(mapcar '(lambda (n) (* y n)) y-axis))))

;; Build model-space boundary corners and the projection data for one viewport.
;; DXF group 12 is the view-center offset from target (group 17); groups 40/41
;; give the paper-space aspect ratio and group 45 gives the model-space height.
;; Group 51 is the view twist. The result is:
;;   (corners target x-axis y-axis view-center half-width half-height)
(defun vtu:viewport-data (ename / ed center direction target twist paper-width paper-height view-height normal x-axis y-axis x-base y-base cs sn half-width half-height corners)
	(setq ed (entget ename)
		  center (cdr (assoc 12 ed))
		  direction (cdr (assoc 16 ed))
		  target (cdr (assoc 17 ed))
		  twist (if (assoc 51 ed) (cdr (assoc 51 ed)) 0.0)
		  paper-width (cdr (assoc 41 ed))
		  paper-height (cdr (assoc 40 ed))
		  view-height (cdr (assoc 45 ed)))
	(if (and center direction target paper-width paper-height view-height
			 (> paper-height 0.0) (> view-height 0.0))
		(progn
			(setq normal (vtu:unit direction))
			(if normal
				(progn
					(setq x-axis
						(if (and (< (abs (car normal)) (/ 1.0 64.0))
								 (< (abs (cadr normal)) (/ 1.0 64.0)))
							(vtu:unit (vtu:cross '(0.0 1.0 0.0) normal))
							(vtu:unit (vtu:cross '(0.0 0.0 1.0) normal))))
					(if x-axis
						(progn
							(setq y-axis (vtu:cross normal x-axis)
								  x-base x-axis
								  y-base y-axis
								  cs (cos twist)
								  sn (sin twist)
								  x-axis (mapcar '+ (mapcar '(lambda (v) (* cs v)) x-base)
												 (mapcar '(lambda (v) (* sn v)) y-base))
								  y-axis (mapcar '+ (mapcar '(lambda (v) (* cs v)) y-base)
												 (mapcar '(lambda (v) (* (- sn) v)) x-base))
								  half-width (* 0.5 view-height (/ paper-width paper-height))
								  half-height (* 0.5 view-height)
								  ;; DCS view-center coordinates are offsets from the WCS target.
								  corners
									(list
										(vtu:dcs-to-wcs target (- (car center) half-width)
														(- (cadr center) half-height)
														x-axis y-axis)
										(vtu:dcs-to-wcs target (+ (car center) half-width)
														(- (cadr center) half-height)
														x-axis y-axis)
										(vtu:dcs-to-wcs target (+ (car center) half-width)
														(+ (cadr center) half-height)
														x-axis y-axis)
										(vtu:dcs-to-wcs target (- (car center) half-width)
														(+ (cadr center) half-height)
														x-axis y-axis)))
							(list corners target x-axis y-axis center
								  half-width half-height))))))))

;; Collect enabled floating viewports belonging to a layout. Viewport number 1
;; is the paper-space viewport and is not a model-space viewing window.
(defun vtu:layout-viewports (layout / block obj ename ed number data result)
	(setq block (vla-get-Block layout)
		  result '())
	(vlax-for obj block
		(if (= (vla-get-ObjectName obj) "AcDbViewport")
			(progn
				(setq ename (vlax-vla-object->ename obj)
					  ed (entget ename)
					  number (cdr (assoc 69 ed)))
				;; Viewport 1 represents the paper-space layout itself.
				(if (and number (> number 1)
						 (or (null (assoc 68 ed)) (/= (cdr (assoc 68 ed)) 0))
						 (setq data (vtu:viewport-data ename)))
					(setq result (cons data result)))))
		)
	(reverse result))

;; Return entity names for direct block references in model space.
(defun vtu:modelspace-inserts (doc / space obj result)
	(setq space (vla-get-ModelSpace doc)
		  result '())
	(vlax-for obj space
		(if (= (vla-get-ObjectName obj) "AcDbBlockReference")
			(setq result (cons (vlax-vla-object->ename obj) result))))
	(reverse result))

;; Test whether a block reference's WCS bounding box overlaps the model-space
;; rectangle represented by a viewport. Project all eight bounding-box corners
;; onto the viewport's DCS axes, then compare their ranges with the view bounds.
(defun vtu:object-overlaps-viewport-p (ename viewport / obj min-pt max-pt corners target x-axis y-axis center half-width half-height x-values y-values min-x max-x min-y max-y)
	(setq obj (vlax-ename->vla-object ename))
	(vla-GetBoundingBox obj 'min-pt 'max-pt)
	(setq min-pt (vlax-safearray->list min-pt)
		  max-pt (vlax-safearray->list max-pt)
		  corners
			(list
				(list (car min-pt) (cadr min-pt) (caddr min-pt))
				(list (car min-pt) (cadr min-pt) (caddr max-pt))
				(list (car min-pt) (cadr max-pt) (caddr min-pt))
				(list (car min-pt) (cadr max-pt) (caddr max-pt))
				(list (car max-pt) (cadr min-pt) (caddr min-pt))
				(list (car max-pt) (cadr min-pt) (caddr max-pt))
				(list (car max-pt) (cadr max-pt) (caddr min-pt))
				(list (car max-pt) (cadr max-pt) (caddr max-pt)))
		  target (nth 1 viewport)
		  x-axis (nth 2 viewport)
		  y-axis (nth 3 viewport)
		  center (nth 4 viewport)
		  half-width (nth 5 viewport)
		  half-height (nth 6 viewport)
		  x-values
			(mapcar
				'(lambda (point)
					(vtu:dot (mapcar '- point target) x-axis))
				corners)
		  y-values
			(mapcar
				'(lambda (point)
					(vtu:dot (mapcar '- point target) y-axis))
				corners)
		  min-x (apply 'min x-values)
		  max-x (apply 'max x-values)
		  min-y (apply 'min y-values)
		  max-y (apply 'max y-values))
	(and (<= min-x (+ (car center) half-width))
		 (>= max-x (- (car center) half-width))
		 (<= min-y (+ (cadr center) half-height))
		 (>= max-y (- (cadr center) half-height))))

;; Return a dynamic block's effective name where supported; ordinary blocks
;; fall back to their DXF group-2 name.
(defun vtu:effective-name (ename / obj result)
	(setq obj (vlax-ename->vla-object ename)
		  result (vl-catch-all-apply 'vlax-get-property (list obj 'EffectiveName)))
	(if (vl-catch-all-error-p result)
		(cdr (assoc 2 (entget ename)))
		result))

;; Replace the PAGE attribute's contents with the supplied field expression.
;; Return true if a PAGE attribute was found and updated.
(defun vtu:set-page-field (ename field-code / obj attrs attr updated)
	(setq obj (vlax-ename->vla-object ename)
		  updated nil)
	(if (= :vlax-true (vla-get-HasAttributes obj))
		(progn
			(setq attrs (vlax-safearray->list (vlax-variant-value (vla-GetAttributes obj))))
			(foreach attr attrs
				(if (= (strcase (vla-get-TagString attr)) "PAGE")
					(progn
						(vla-put-TextString attr field-code)
						(vla-Update attr)
						(setq updated T))))))
	updated)

;; Process layouts independently so each matching tag receives that layout's
;; PAGE LINK field. A tag visible on multiple layouts will be updated for each
;; one, with the last processed layout's field remaining on that shared insert.
(defun vtu:update-layouts (layouts inserts / layout layout-name page-id field-code viewports ename ed count layout-count tag-count visible-count)
	(setq count 0)
	(vlax-for layout layouts
		(if (= :vlax-false (vla-get-ModelType layout))
			(progn
				(setq layout-name (vla-get-Name layout)
					  page-id (vtu:get-page-link-id layout-name))
				(if page-id
					(progn
						(setq field-code
							(strcat "%<\\AcObjProp Object(%<\\_ObjId "
									page-id ">%).TextString>%")
							  viewports (vtu:layout-viewports layout)
							  layout-count 0
							  tag-count 0
							  visible-count 0)
						(foreach ename inserts
							(setq ed (entget ename))
							(if (= (strcase (vtu:effective-name ename)) "EDGE TAG BLOCK")
								(progn
									(setq tag-count (1+ tag-count))
									(if (vl-some
											'(lambda (viewport)
												(vtu:object-overlaps-viewport-p ename viewport))
											viewports)
										(progn
											(setq visible-count (1+ visible-count))
											(if (vtu:set-page-field ename field-code)
												(setq count (1+ count)
													  layout-count (1+ layout-count))))))))
						(princ (strcat "\n" layout-name ": "
									   (itoa (length viewports)) " viewport(s), "
									   (itoa tag-count) " EDGE TAG BLOCK reference(s), "
									   (itoa visible-count) " in viewport(s), "
									   (itoa layout-count) " PAGE attribute(s) updated.")))
					(princ (strcat "\n" layout-name
								   ": no PAGE LINK block with a PAGE attribute found; skipped.")))))
	)
	count)

;; Public command entry point. Catch and report processing errors to the command
;; line rather than presenting a partial run as successful.
(defun c:VTAGUPDATE (/ acad doc layouts inserts result)
	(setq acad (vlax-get-acad-object)
		  doc (vla-get-ActiveDocument acad)
		  layouts (vla-get-Layouts doc)
		  inserts (vtu:modelspace-inserts doc)
		  result (vl-catch-all-apply
					'vtu:update-layouts
					(list layouts inserts)))
	(if (vl-catch-all-error-p result)
		(princ (strcat "\nVTAGUPDATE failed: "
					   (vl-catch-all-error-message result)))
		(princ (strcat "\nVTAGUPDATE complete. Updated "
					   (itoa result) " PAGE attribute(s).")))
	(princ))

(princ "\nVTAGUPDATE loaded. Type VTAGUPDATE to update layout PAGE attributes.")