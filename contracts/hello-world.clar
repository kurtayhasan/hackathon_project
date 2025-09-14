;; A simple contract demonstrating basic Clarity constructs.  It returns
;; static values, echoes input and conditionally returns errors.  Included
;; primarily for educational purposes and unit test examples.

;; Return a greeting
(define-read-only (say-hi)
  (ok "Hello World"))

;; Echo an input integer back to the caller
(define-read-only (echo-number (val int))
  (ok val))

;; Conditionally return an OK or an error code based on a boolean flag
(define-public (check-it (flag bool))
  (if flag
      (ok 1)
      (err u100)))