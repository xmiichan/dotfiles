;; -*- lexical-binding: t; -*-

(add-to-list 'load-path (expand-file-name "lisp" user-emacs-directory))

;; setup package management
(package-initialize)
(add-to-list 'package-archives '("melpa" . "https://melpa.org/packages/") t)
(unless package-archive-contents
  (package-refresh-contents))

;; keep emacs directory clean
(use-package no-littering
  :ensure t
  :demand t
  :init
  (setq no-littering-etc-directory
        (expand-file-name "etc/" user-emacs-directory)
        no-littering-var-directory
        (expand-file-name "var/" user-emacs-directory))
  :config
  (no-littering-theme-backups)
  (let ((dir (no-littering-expand-var-file-name "lockfiles/")))
    (make-directory dir t)
    (setq lock-file-name-transforms `((".*" ,dir t)))))

(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(load custom-file :no-error :no-message)

;; fix issues with path
(use-package exec-path-from-shell
  :ensure t
  :demand t
  :if (eq system-type 'darwin)
  :custom
  (exec-path-from-shell-arguments nil)
  (exec-path-from-shell-variables
   '("PATH" "MANPATH" "XDG_RUNTIME_DIR" "SSH_AUTH_SOCK"))
  :config
  (exec-path-from-shell-initialize))

(let ((mise-shims (expand-file-name "~/.local/share/mise/shims")))
  (when (file-directory-p mise-shims) 
    (setenv "PATH" (concat mise-shims path-separator (getenv "PATH")))
    (add-to-list 'exec-path mise-shims)))

;; start server if not running
(require 'server)
(setq server-socket-dir
      (expand-file-name
       "emacs" (or (getenv "XDG_RUNTIME_DIR") (getenv "TMPDIR"))))
(unless (server-running-p)
  (server-start))

;; mode line
(column-number-mode 1)
(setq-default mode-line-format
              '("%e" mode-line-front-space
                mode-line-mule-info
                mode-line-client
                mode-line-modified
                mode-line-remote
                " "
                mode-line-buffer-identification
                "  "
                mode-line-position
                (project-mode-line project-mode-line-format)
                (vc-mode vc-mode)
                mode-line-format-right-align
                mode-line-modes
                mode-line-misc-info
                mode-line-end-spaces))
(setopt mode-line-compact 'long
        project-mode-line t)

;; ui cleanup
(menu-bar-mode -1)

(setq mode-line-collapse-minor-modes
      '(dtrt-indent-mode anzu-mode which-key-mode eldoc-mode olivetti-mode))

(unless standard-display-table
  (setq standard-display-table (make-display-table)))
(set-display-table-slot standard-display-table 'vertical-border ?│)

;; terminal
(setopt xterm-tmux-extra-capabilities '(modifyOtherKeys setSelection))
(setopt xterm-set-window-title t)
(setq frame-title-format '("Emacs %+ %b"))
(xterm-mouse-mode 1)
(tty-tip-mode 1)

;; gui
(tool-bar-mode -1)
(when (display-graphic-p)
  (scroll-bar-mode -1))

(add-hook 'server-after-make-frame-hook
          (lambda () (select-frame-set-input-focus (selected-frame))))

(setq default-frame-alist
      '((font . "Sarasa Fixed J-16")
        (ns-appearance . dark)
        (ns-transparent-titlebar . t)))

(custom-set-faces
 '(fixed-pitch ((t (:family "Sarasa Fixed J"))))
 '(fixed-pitch-serif ((t (:family "Sarasa Fixed Slab J"))))
 '(variable-pitch ((t (:family "Sarasa UI J")))))

(when (eq system-type 'darwin)
  (setq ns-command-modifier 'meta
        ns-right-option-modifier nil))

;; theme
(use-package tron-legacy-theme
  :ensure t
  :config
  (load-theme 'tron-legacy :no-confirm))

;; disable annoyances
(setq use-dialog-box nil
      ring-bell-function 'ignore
      inhibit-startup-message t
      display-line-numbers-type 'visual
      tab-always-indent 'complete)
(setq-default indent-tabs-mode nil)

;; make sure ESC ESC ESC doesn't close splits
(advice-add #'keyboard-escape-quit :around
            (lambda (orig)
	      (let ((buffer-quit-function (or buffer-quit-function #'ignore)))
		(funcall orig))))

(defun my/keyboard-quit-dwim ()
  "Smarter `keyboard-quit'. Stolen from Prot.
- When the region is active, disable it.
- When a minibuffer is open, but not focused, close the minibuffer.
- When the Completions buffer is selected, close it.
- In every other case use the regular `keyboard-quit'."
  (interactive)
  (cond
   ((region-active-p)
    (keyboard-quit))
   ((derived-mode-p 'completion-list-mode)
    (delete-completion-window))
   ((> (minibuffer-depth) 0)
    (abort-recursive-edit))
   (t
    (keyboard-quit))))
(global-set-key [remap keyboard-quit] #'my/keyboard-quit-dwim)

;; qol settings
(advice-add #'yes-or-no-p :override #'y-or-n-p)
(dolist (hook '(prog-mode-hook text-mode-hook conf-mode-hook))
  (add-hook hook #'display-line-numbers-mode)
  (add-hook hook #'hl-line-mode))
(recentf-mode 1)
(savehist-mode 1)
(global-auto-revert-mode 1)
(which-key-mode 1)
(repeat-mode 1)

(global-set-key (kbd "C-M-l") #'mode-line-other-buffer)

(setq dired-create-destination-dirs 'ask
      dired-create-destination-dirs-on-trailing-dirsep t
      dired-isearch-filenames 'dwim
      wdired-allow-to-change-permissions t)

(keymap-global-set "C-x C-b" #'ibuffer)
(setq ibuffer-saved-filter-groups
      '(("Dired" (mode . dired-mode))
        ("Org" (or (filename . ".org") (mode . org-mode)))))

(defun my/pulse-current-region (&rest _)
  "Pulse the current implicit or active region."
  (if mark-active
      (pulse-momentary-highlight-region (region-beginning) (region-end))
    (pulse-momentary-highlight-region (mark) (point))))
(advice-add #'kill-ring-save :before #'my/pulse-current-region)

;; project stuff
(setq project-vc-extra-root-markers '(".project"))

(dolist (name '("*scratch*" "*Messages*"))
  (when-let* ((buffer (get-buffer name)))
    (with-current-buffer buffer
      (setq default-directory "~/"))))

(global-set-key (kbd "C-x ,") #'project-switch-to-buffer)

;; treesitter
(setopt treesit-enabled-modes t)
(setq treesit-auto-install-grammar 'ask)

;; lsp
(dolist (hook '(rust-ts-mode-hook
                typescript-ts-mode-hook tsx-ts-mode-hook
                c-mode-hook c-ts-mode-hook c++-mode-hook c++-ts-mode-hook
                sh-mode-hook bash-ts-mode-hook
		ruby-ts-mode-hook))
  (add-hook hook #'eglot-ensure))
(setq flymake-show-diagnostics-at-end-of-line 'short)

(global-set-key (kbd "C-c l a") #'eglot-code-actions)
(global-set-key (kbd "C-c l r") #'eglot-rename)
(global-set-key (kbd "C-c l h") #'eldoc)
(global-set-key (kbd "C-c l f") #'eglot-format)
(global-set-key (kbd "C-c l F") #'eglot-format-buffer)

;; useful packages
(use-package vertico
  :ensure t
  :init
  (vertico-mode))

(use-package marginalia
  :ensure t
  :init
  (marginalia-mode))

(use-package orderless
  :ensure t
  :custom
  (completion-styles '(orderless basic))
  (completion-category-overrides '((file (styles partial-completion))))
  (completion-category-defaults nil)
  (completion-pcm-leading-wildcard t))

(use-package consult
  :ensure t
  :bind
  (([remap switch-to-buffer] . consult-buffer)
   ([remap project-switch-to-buffer] . consult-project-buffer)
   ([remap yank-pop] . consult-yank-pop)
   ([remap imenu] . consult-imenu)
   ("M-g M-g" . consult-line)
   ("M-g o" . consult-outline)
   ("M-g f" . consult-flymake)
   ("M-s M-s" . consult-ripgrep)
   ("M-s k" . consult-focus-lines)
   :map minibuffer-local-map
   ("M-r" . consult-history))
  :init
  (setq xref-show-xrefs-function #'consult-xref
        xref-show-definitions-function #'consult-xref))

(use-package corfu
  :ensure t
  :custom
  (corfu-cycle t)
  (corfu-auto nil)
  (corfu-auto-delay 0.2)
  :init
  (global-corfu-mode)
  (corfu-history-mode)
  (corfu-popupinfo-mode))

(autoload 'dabbrev-capf "dabbrev")

(defun my/dabbrev-without-comments ()
  (unless (nth 8 (syntax-ppss))
    (dabbrev-capf)))

(add-hook 'prog-mode-hook
          (lambda ()
            (add-hook 'completion-at-point-functions
                      #'my/dabbrev-without-comments 90 t)))

(use-package helpful
  :ensure t
  :bind
  (([remap describe-function] . #'helpful-function)
   ([remap describe-variable] . #'helpful-variable)
   ([remap describe-command] . #'helpful-command)
   ([remap describe-key] . #'helpful-key)))

(use-package paredit
  :ensure t
  :hook
  ((emacs-lisp-mode lisp-mode lisp-interaction-mode) . enable-paredit-mode)
  :config
  ;; make keys work in terminal
  (keymap-unset paredit-mode-map "M-s" t)
  (keymap-set paredit-mode-map "M-D" #'paredit-splice-sexp)
  (keymap-set paredit-mode-map "C-c <right>" #'paredit-forward-slurp-sexp)
  (keymap-set paredit-mode-map "C-c M-<left>" #'paredit-backward-slurp-sexp)
  (keymap-set paredit-mode-map "C-c <left>" #'paredit-forward-barf-sexp)
  (keymap-set paredit-mode-map "C-c M-<right>" #'paredit-backward-barf-sexp)
  (keymap-set paredit-mode-map "C-c <up>" #'paredit-splice-sexp-killing-backward)
  (keymap-set paredit-mode-map "C-c <down>" #'paredit-splice-sexp-killing-forward)
  (defvar-keymap paredit-slurp-barf-repeat-map
    :repeat t
    "<right>" #'paredit-forward-slurp-sexp
    "M-<left>" #'paredit-backward-slurp-sexp
    "<left>" #'paredit-forward-barf-sexp
    "M-<right>" #'paredit-backward-barf-sexp))

(use-package multiple-cursors
  :ensure t
  :bind
  (("C-c C-n" . #'mc/mark-next-like-this)
   ("C-c C-p" . #'mc/mark-previous-like-this)
   ("C-c C-a" . #'mc/mark-all-dwim)
   ("C-c C-l" . #'mc/edit-lines)
   (:repeat-map mc/repeat-map
                ("C-n" . #'mc/mark-next-like-this)
                ("C-p" . #'mc/mark-previous-like-this))))

(use-package magit
  :ensure t
  :bind
  (("C-x g" . #'magit)))

(use-package git-gutter
  :ensure t
  :config
  (git-gutter-mode +1) [O]
  :custom
  (git-gutter:added-sign "│")
  (git-gutter:modified-sign "│")
  (git-gutter:deleted-sign "-"))

(use-package avy
  :ensure t
  :bind
  (("M-'" . #'avy-goto-char-timer)))

(use-package anzu
  :ensure t
  :config
  (global-anzu-mode +1)
  :bind
  (([remap query-replace] . #'anzu-query-replace)
   ([remap query-replace-regexp] . #'anzu-query-replace-regexp)))

(use-package dtrt-indent
  :ensure t
  :config
  (dtrt-indent-global-mode 1))

;; spelling
(use-package jinx
  :ensure t
  :hook (text-mode . jinx-mode)
  :bind (("C-c s" . jinx-correct)
         ("C-c $" . jinx-languages)))

;; csv
(use-package csv-mode
  :ensure t
  :hook
  ((csv-mode . csv-align-mode)
   (csv-mode . csv-header-line))
  :custom (csv-align-max-width 60))

;; org mode fun
(use-package org
  :ensure t
  :hook
  ((org-mode . org-indent-mode)
   (org-mode . visual-line-mode)
   (org-mode . (lambda ()
                 (hl-line-mode -1)
                 (display-line-numbers-mode -1)))))

(use-package org-modern
  :ensure t
  :after (org)
  :config
  (global-org-modern-mode 1))

;; manuscripts
(use-package olivetti
  :ensure t)

(use-package manuscript-mode
  :load-path "lisp"
  :mode "\\.ws\\'"
  :hook
  ((manuscript-mode . (lambda ()
                       (display-line-numbers-mode -1)
                       (electric-indent-local-mode -1 )
                       (setq-local corfu-auto nil)
                       (hl-line-mode -1)
                       (olivetti-mode 1)))))

;; mail
(require 'my-mail)

(load (expand-file-name "local.el" user-emacs-directory) :no-error :no-message)
