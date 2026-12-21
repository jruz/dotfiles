#!/usr/bin/env steel

(define (evaluate form)
  (with-handler
    (lambda (error) (displayln error))
    (begin
      (write (eval form))
      (newline))))

(define (repl)
  (let ((form (read)))
    (unless (eof-object? form)
      (evaluate form)
      (display "steel> ")
      (flush-output-port (current-output-port))
      (repl))))

(repl)
