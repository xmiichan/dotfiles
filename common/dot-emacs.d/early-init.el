;; -*- lexical-binding: t; -*-

(let ((threshold gc-cons-threshold))
  (setq gc-cons-threshold most-positive-fixnum)
  (add-hook 'emacs-startup-hook
            (lambda () (setq gc-cons-threshold threshold))))

(setq warning-suppress-log-types '((files missing-lexbind-cookie)))
