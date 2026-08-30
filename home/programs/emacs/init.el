;; separated file for emacs auto-generating config
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))

;; performance
(setq read-process-output-max (* 1024 1024))
(setq gc-cons-threshold (* 100 1024 1024))

;; font
(add-to-list 'default-frame-alist '(font . "JetBrainsMono Nerd Font-14"))

;; ux
(custom-set-variables
 '(inhibit-startup-screen t)
)
(tool-bar-mode 0)
(menu-bar-mode 0)
(scroll-bar-mode 0)
(setq display-line-numbers-type 't)
(global-display-line-numbers-mode)

(save-place-mode 1)
(recentf-mode 1)
(savehist-mode 1)

;; theme
(setq custom-safe-themes t)
(load-theme 'gruvbox-dark-hard t)

;; indent bars
(require 'indent-bars)
(add-hook 'prog-mode-hook #'indent-bars-mode)

;; cursor line highlight
(global-hl-line-mode 1)
(set-face-background 'hl-line "#282828")

;; corfu
(global-corfu-mode 1)
(setq corfu-auto nil)

;; enabling
(vertico-mode 1)
(marginalia-mode 1)
(projectile-mode 1)
(yas-global-mode 1)
(setq completion-styles '(orderless basic))

;; https://blog.tjll.net/asynchronous-emacs-direnv-devshells/
;; direnv devshells
(require 'envrc)
(envrc-global-mode 1)

;; defer functions that need the devshell's exec-path (eglot-ensure,
;; racket-xp-mode) until envrc finishes loading, with a modeline
;; indicator while waiting
(defface andi/direnv-defer-waiting-face
  '((t :inherit warning))
  "Face used for the modeline indicator while envrc is loading.")

(defvar-local andi/direnv-defer--fns nil
  "Functions to fire once envrc has finished applying the environment.")

(defun andi/direnv-defer--maybe (original-fn)
  "Call ORIGINAL-FN now, or defer it until envrc finishes loading."
  (if (and (or (bound-and-true-p envrc-global-mode)
               (bound-and-true-p envrc-mode))
           (not (member envrc--status '(on error))))
      (push original-fn andi/direnv-defer--fns)
    (funcall original-fn)))

(defun andi/direnv-defer--eglot-ensure (original-fn)
  "If envrc is active and still loading, defer ORIGINAL-FN."
  (andi/direnv-defer--maybe original-fn))

(defun andi/direnv-defer--racket-xp-mode (original-fn &rest args)
  "If envrc is active and still loading, defer ORIGINAL-FN with ARGS."
  (andi/direnv-defer--maybe (lambda () (apply original-fn args))))

(defun andi/direnv-defer--flush (buf &optional _result)
  "Fire the deferred functions for BUF once envrc applies the environment."
  (with-current-buffer buf
    (dolist (fn andi/direnv-defer--fns)
      (funcall fn))
    (setq andi/direnv-defer--fns nil)))

(defun andi/direnv-defer-mode-info ()
  "Show a waiting icon if any buffer is pending on envrc."
  (if (and (boundp 'andi/direnv-defer--fns)
           andi/direnv-defer--fns)
      (concat " [" (propertize "envrc ⌛ eglot" 'face 'andi/direnv-defer-waiting-face) "] ")
    ""))

(define-minor-mode andi/direnv-defer-mode
  "Global minor mode that pauses functions needing the devshell's
exec-path until envrc finishes loading it."
  :global t
  :init-value nil
  (if andi/direnv-defer-mode
      (progn
        (advice-add 'eglot-ensure :around #'andi/direnv-defer--eglot-ensure)
        (advice-add 'racket-xp-mode :around #'andi/direnv-defer--racket-xp-mode)
        (advice-add 'envrc--apply :after #'andi/direnv-defer--flush)
        (add-to-list 'global-mode-string '(:eval (andi/direnv-defer-mode-info))))
    (advice-remove 'eglot-ensure #'andi/direnv-defer--eglot-ensure)
    (advice-remove 'racket-xp-mode #'andi/direnv-defer--racket-xp-mode)
    (advice-remove 'envrc--apply #'andi/direnv-defer--flush)
    (setq global-mode-string
          (remove '(:eval (andi/direnv-defer-mode-info)) global-mode-string))))

(andi/direnv-defer-mode 1)

(add-hook 'prog-mode-hook
  (lambda ()
    (unless (derived-mode-p 'racket-mode)
      (eglot-ensure))))
            
;; emacs dir
(setq backup-directory-alist
      `((".*" . ,(expand-file-name "file-backups/" user-emacs-directory))))

(setq auto-save-file-name-transforms
      `((".*" ,(expand-file-name "auto-saves/" user-emacs-directory) t)))


;; Duplicate line
(defun duplicate-line ()
  "Duplicate current line"
  (interactive)
  (let ((column (- (point) (point-at-bol)))
	(line (let ((s (thing-at-point 'line t)))
		(if s (string-remove-suffix "\n" s) ""))))
    (move-end-of-line 1)
    (newline)
    (insert line)
    (move-beginning-of-line 1)
    (forward-char column)))

(global-set-key (kbd "C-,") 'duplicate-line)

;; Move text
(require 'move-text)
(global-set-key (kbd "M-p") 'move-text-up)
(global-set-key (kbd "M-n") 'move-text-down)

;; Meow
(require 'meow)

;; Keybinding QWERTY
(defun meow-setup ()
  (setq meow-cheatsheet-layout meow-cheatsheet-layout-qwerty)
  (meow-motion-define-key
   '("j" . meow-next)
   '("k" . meow-prev)
   '("<escape>" . ignore))
  (meow-leader-define-key
   ;; Use SPC (0-9) for digit arguments.
   '("1" . meow-digit-argument)
   '("2" . meow-digit-argument)
   '("3" . meow-digit-argument)
   '("4" . meow-digit-argument)
   '("5" . meow-digit-argument)
   '("6" . meow-digit-argument)
   '("7" . meow-digit-argument)
   '("8" . meow-digit-argument)
   '("9" . meow-digit-argument)
   '("0" . meow-digit-argument)
   '("/" . meow-keypad-describe-key)
   '("?" . meow-cheatsheet))
  (meow-normal-define-key
   '("0" . meow-expand-0)
   '("9" . meow-expand-9)
   '("8" . meow-expand-8)
   '("7" . meow-expand-7)
   '("6" . meow-expand-6)
   '("5" . meow-expand-5)
   '("4" . meow-expand-4)
   '("3" . meow-expand-3)
   '("2" . meow-expand-2)
   '("1" . meow-expand-1)
   '("-" . negative-argument)
   '(";" . meow-reverse)
   '("," . meow-inner-of-thing)
   '("." . meow-bounds-of-thing)
   '("[" . meow-beginning-of-thing)
   '("]" . meow-end-of-thing)
   '("a" . meow-append)
   '("A" . meow-open-below)
   '("b" . meow-back-word)
   '("B" . meow-back-symbol)
   '("c" . meow-change)
   '("d" . meow-delete)
   '("D" . meow-backward-delete)
   '("e" . meow-next-word)
   '("E" . meow-next-symbol)
   '("f" . meow-find)
   '("g" . meow-cancel-selection)
   '("G" . meow-grab)
   '("h" . meow-left)
   '("H" . meow-left-expand)
   '("i" . meow-insert)
   '("I" . meow-open-above)
   '("j" . meow-next)
   '("J" . meow-next-expand)
   '("k" . meow-prev)
   '("K" . meow-prev-expand)
   '("l" . meow-right)
   '("L" . meow-right-expand)
   '("m" . meow-join)
   '("n" . meow-search)
   '("o" . meow-block)
   '("O" . meow-to-block)
   '("p" . meow-yank)
   '("q" . meow-quit)
   '("Q" . meow-goto-line)
   '("r" . meow-replace)
   '("R" . meow-swap-grab)
   '("s" . meow-kill)
   '("t" . meow-till)
   '("u" . meow-undo)
   '("U" . meow-undo-in-selection)
   '("v" . meow-visit)
   '("w" . meow-mark-word)
   '("W" . meow-mark-symbol)
   '("x" . meow-line)
   '("X" . meow-goto-line)
   '("y" . meow-save)
   '("Y" . meow-sync-grab)
   '("z" . meow-pop-selection)
   '("'" . repeat)
   '("<escape>" . ignore)))

(meow-setup)
(meow-global-mode 1)

(load custom-file t)
