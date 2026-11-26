;;; manuscript-mode.el --- WordStar-stle manuscripts -*- lexical-binding: t -*-

(require 'font-lock)

(defface manuscript-italic '((t :slant italic))
  "Face for text between ^Y marks.")

(defface manuscript-bold '((t :weight bold))
  "Face for text between ^B marks.")

(defface manuscript-underline '((t :underline t))
  "Face for text between ^U marks.")

(defface manuscript-strike '((t :strike-through t))
  "Face for text between ^X marks.")

(defconst manuscript-marks
  '((?\C-y . manuscript-italic)
    (?\C-b . manuscript-bold)
    (?\C-u . manuscript-underline)
    (?\C-x . manuscript-strike))
  "Mark characters and the face applied between a pair of them.")

(defconst manuscript-font-lock-keywords
  (mapcar (lambda (mark)
            (let ((char (string (car mark))))
              `(,(concat char "[^" char "]*" char)
                0 ',(cdr mark) append)))
          manuscript-marks)
  "Font-lock keywords for `manuscript-mode'.")

(defun manuscript--extend-region ()
  "Extend the font-lock region to whole paragraphs.
A pair of marks can span several hard-wrapped lines."
  (let ((beg (save-excursion
               (goto-char font-lock-beg)
               (backward-paragraph)
               (point)))
        (end (save-excursion
               (goto-char font-lock-end)
               (forward-paragraph)
               (point))))
    (prog1 (or (< beg font-lock-beg) (> end font-lock-end))
      (setq font-lock-beg beg
            font-lock-end end))))

(defun manuscript--hide-marks ()
  "Give mark characters zero display width in this buffer.
Zero width also makes `current-column' skip them, so filling and
justification line up with the displayed text."
  (setq buffer-display-table
        (if standard-display-table
            (copy-sequence standard-display-table)
          (make-display-table)))
  (dolist (mark manuscript-marks)
    (aset buffer-display-table (car mark) [])))

(defconst manuscript--abbreviation-gap "[.?!][]\"')}]*\\( \\)[^ \n]"
  "Regexp whose first group is the single space after an abbreviation.")

(defun manuscript--justify-skipping-abbreviations (justify &rest args)
  "Call JUSTIFY with ARGS without padding the gap after an abbreviation.
Under `sentence-end-double-space', a period followed by one space is
an abbreviation.  Padding that gap would make it look like a sentence
end, which every later refill keeps.  The gap is hidden from JUSTIFY
as a no-break space and restored afterwards."
  (if (not (derived-mode-p 'manuscript-mode))
      (apply justify args)
    (let ((gaps nil))
      (save-excursion
        (beginning-of-line)
        (while (re-search-forward manuscript--abbreviation-gap
                                  (line-end-position) t)
          (goto-char (match-beginning 1))
          (delete-char 1)
          (push (point-marker) gaps)
          (insert ?\N{NO-BREAK SPACE})))
      (unwind-protect
          (apply justify args)
        (save-excursion
          (dolist (gap gaps)
            (goto-char gap)
            (when (eq (char-after) ?\N{NO-BREAK SPACE})
              (delete-char 1)
              (insert ?\s))
            (set-marker gap nil)))))))

(advice-add 'justify-current-line :around
            #'manuscript--justify-skipping-abbreviations)

(defun manuscript-unjustify ()
  "Remove justification padding from the paragraph or the region."
  (interactive "*")
  (save-excursion
    (if (use-region-p)
        (unjustify-region (region-beginning) (region-end))
      (let ((end (progn (fill-forward-paragraph 1) (point)))
            (beg (progn (fill-forward-paragraph -1) (point))))
        (unjustify-region beg end)))))

(defun manuscript-insert-mark (face)
  "Wrap the region in the mark for FACE, or insert a pair around point."
  (let ((char (car (rassq face manuscript-marks))))
    (if (use-region-p)
        (let ((beg (region-beginning))
              (end (region-end)))
          (save-excursion
            (goto-char end)
            (insert char)
            (goto-char beg)
            (insert char)))
      (insert char char)
      (backward-char))))

(defun manuscript-italic ()
  "Mark the region, or a new span at point, as italic."
  (interactive)
  (manuscript-insert-mark 'manuscript-italic))

(defun manuscript-bold ()
  "Mark the region, or a new span at point, as bold."
  (interactive)
  (manuscript-insert-mark 'manuscript-bold))

(defun manuscript-underline ()
  "Mark the region, or a new span at point, as underlined."
  (interactive)
  (manuscript-insert-mark 'manuscript-underline))

(defun manuscript-strike ()
  "Mark the region, or a new span at point, as struck through."
  (interactive)
  (manuscript-insert-mark 'manuscript-strike))

(defun manuscript-align-right ()
  "Right-align the current line."
  (interactive)
  (justify-current-line 'right t t))

(defun manuscript-align-left ()
  "Remove the current line's alignment."
  (interactive)
  (indent-line-to 0))

(defvar-keymap manuscript-mode-map
  "TAB" #'self-insert-command
  "C-c i" #'manuscript-italic
  "C-c b" #'manuscript-bold
  "C-c u" #'manuscript-underline
  "C-c x" #'manuscript-strike
  "C-c C-l" #'manuscript-align-left
  "C-c C-r" #'manuscript-align-right
  "C-c C-c" #'center-line
  "C-c C-f" #'refill-mode
  "C-c C-j" #'manuscript-unjustify
  "M-RET" #'completion-at-point)

;;;###autoload
(define-derived-mode manuscript-mode paragraph-indent-text-mode "Manuscript"
  "Major mode for WordStar-style manuscripts.
Formatting marks are control characters around the text: ^Y italic,
^B bold, ^U underline, ^X strikethrough.  Marks are hidden and take
no width.  A tab-indented line starts a paragraph; a blank line is a
scene break; a line indented with spaces is centered or aligned and
never filled.  Paragraphs are hard-wrapped at 72 columns and fully
justified with real spaces.  Reflow with \\[fill-paragraph], or
toggle automatic reflow with \\[refill-mode].

\\{manuscript-mode-map}"
  (setq-local fill-column 72
              default-justification 'full
              indent-tabs-mode nil
              truncate-lines t
              font-lock-multiline t
              font-lock-defaults '(manuscript-font-lock-keywords t)
              paragraph-start "\t\\|[ \t\f]*$\\| +\\S-"
              paragraph-separate "[ \t\f]*$\\| +\\S-")
  (add-hook 'font-lock-extend-region-functions
            #'manuscript--extend-region nil t)
  (manuscript--hide-marks)
  (auto-fill-mode 1))

(provide 'manuscript-mode)
;;; manuscript-mode.el ends here
