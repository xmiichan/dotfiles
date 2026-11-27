;;; my-mail.el --- Mail setup with mu4e -*- lexical-binding: t -*-

(defun my/khard-addresses ()
  "Return khard's addresses as \"Name <email>\" strings."
  (mapcar (lambda (line)
            (pcase-let ((`(,email ,name . ,_) (split-string line "\t")))
              (if (string-empty-p name)
                  email
                (format "%s <%s>" name email))))
          (process-lines "khard" "email" "--parsable"
                         "--remove-first-line")))

(defun my/khard-complete-address ()
  "Complete khard addresses in To, Cc and Bcc.
Non-exclusive, so mu4e's own contacts take over when khard has no
match."
  (require 'mailabbrev)
  (when (and (executable-find "khard")
             (mail-abbrev-in-expansion-header-p))
    (let ((beg (save-excursion
                 (skip-chars-backward "^:,\n")
                 (skip-chars-forward " \t")
                 (point))))
      (list beg (point) (my/khard-addresses) :exclusive 'no))))

(add-hook 'mu4e-compose-mode-hook
          (lambda ()
            (setq-local corfu-auto nil)
            (add-hook 'completion-at-point-functions
                      #'my/khard-complete-address -20 t)))

(use-package mu4e
  :when (executable-find "mu")
  :init
  (require 'mu4e-autoloads)
  :custom
  (user-mail-address
   (string-trim
    (shell-command-to-string "~/.dotfiles/scripts/mail-user")))
  (mail-user-agent 'mu4e-user-agent)
  (read-mail-command 'mu4e)
  (mu4e-get-mail-command "mbsync posteo")
  (mu4e-change-filenames-when-moving t)
  (mu4e-drafts-folder "/Drafts")
  (mu4e-sent-folder "/Sent")
  (mu4e-trash-folder "/Trash")
  (mu4e-refile-folder "/Archive")
  (mu4e-attachment-dir (expand-file-name "~/Downloads"))
  (mu4e-bookmarks
   '((:name "Inbox" :key ?i :query "maildir:/INBOX")
     (:name "Unread" :key ?u
      :query "flag:unread AND NOT maildir:/Trash AND NOT maildir:/Junk")
     (:name "Today" :key ?t :query "date:today..now")
     (:name "Last 7 days" :key ?w :query "date:7d..now")))
  (sendmail-program "msmtp")
  (message-send-mail-function #'message-send-mail-with-sendmail)
  (message-sendmail-envelope-from 'header)
  (mm-discouraged-alternatives '("text/html" "text/richtext"))
  (shr-use-colors nil)
  (shr-max-width 80)
  (gnus-treat-strip-multiple-blank-lines t)
  (gnus-treat-strip-leading-blank-lines t)
  (gnus-treat-strip-trailing-blank-lines 'last)
  (gnus-article-date-headers '(combined-local-lapsed))
  (mu4e-headers-fields '((:relative-date . 11)
                         (:flags . 6)
                         (:from . 22)
                         (:subject)))
  :config
  (add-to-list 'mu4e-header-info-custom
               '(:relative-date
                 . ( :name "Date" :shortname "Date"
                     :help "Today or weekday, with time, for a week"
                     :function
                     (lambda (msg)
                       (let* ((date (mu4e-message-field msg :date))
                              (days (- (time-to-days nil)
                                       (time-to-days date))))
                         (pcase days
                           (0 (format-time-string "today %H:%M" date))
                           ((pred (> 7)) (format-time-string "%a %H:%M" date))
                           (_ (format-time-string mu4e-headers-date-format
                                                  date))))))))
  (setq mu4e-headers-thread-root-prefix '("" . "")
        mu4e-headers-thread-first-child-prefix '("├─ " . "├─ ")
        mu4e-headers-thread-child-prefix '("├─ " . "├─ ")
        mu4e-headers-thread-last-child-prefix '("└─ " . "└─ ")
        mu4e-headers-thread-connection-prefix '("│  " . "│  ")
        mu4e-headers-thread-blank-prefix '("   " . "   ")
        mu4e-headers-thread-orphan-prefix '("┬─ " . "┬─ ")
        mu4e-headers-thread-single-orphan-prefix '("── " . "── ")
        mu4e-headers-thread-duplicate-prefix '("══ " . "══ "))
  (set-face-attribute 'mu4e-thread-fold-face nil :underline nil))

(provide 'my-mail)
;;; my-mail.el ends here
