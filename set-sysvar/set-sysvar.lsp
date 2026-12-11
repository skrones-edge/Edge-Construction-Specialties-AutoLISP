;; ECSETVARS
;; Sets the routine's configured drawing system variables and reports changes.

(defun c:ECSETVARS (/ settings changed setting name value)
  (setq settings
    '(("DIMASSOC" . 2)
      ("FRAME" . 0)
      ("WIPEOUTFRAME" . 0)
    )
  )

  (foreach setting settings
    (setq name (car setting)
          value (cdr setting))
    (if (/= (getvar name) value)
      (progn
        (setvar name value)
        (setq changed (cons name changed))
      )
    )
  )

  (if changed
    (progn
      (princ "\nChanged system variable(s):")
      (foreach name (reverse changed)
        (princ (strcat " " name))
      )
    )
    (princ "\nNo changes made; all requested values are already set.")
  )
  (princ)
)