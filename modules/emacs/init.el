;;; init.el --- Andi's Emacs configuration -*- lexical-binding: t; -*-

(require 'subr-x)

(eval-when-compile
  (require 'use-package)
  (setq use-package-expand-minimally t))

(defvar andi/theme-mono-font)
(defvar andi/theme-hl-line)

;; XDG DIRECTORIES
;; Keep state in XDG_STATE_HOME and native-comp cache in XDG_CACHE_HOME.
;; Guarded against noninteractive batch byte-compilation inside the Nix sandbox.
(use-package no-littering
  :if (not noninteractive)
  :no-require t
  :defines (no-littering-etc-directory no-littering-var-directory)
  :functions (no-littering-expand-var-file-name)
  :init
  (let ((xdg-config (or (getenv "XDG_CONFIG_HOME") (expand-file-name "~/.config")))
        (xdg-state (or (getenv "XDG_STATE_HOME") (expand-file-name "~/.local/state")))
        (xdg-cache (or (getenv "XDG_CACHE_HOME") (expand-file-name "~/.cache"))))
    (setq no-littering-etc-directory (expand-file-name "emacs/etc/" xdg-config)
          no-littering-var-directory (expand-file-name "emacs/" xdg-state))
    (when (fboundp 'startup-redirect-eln-cache)
      (startup-redirect-eln-cache (expand-file-name "emacs/eln-cache/" xdg-cache))))
  :config
  (require 'no-littering)
  (setq custom-file (no-littering-expand-var-file-name "custom.el")
        backup-directory-alist
        `((".*" . ,(no-littering-expand-var-file-name "file-backups/"))))
  (let ((auto-save-directory (no-littering-expand-var-file-name "auto-saves/")))
    (make-directory auto-save-directory t)
    (setq auto-save-file-name-transforms
          `((".*" ,auto-save-directory t)))))

;; CORE EMACS
(use-package emacs
  :custom
  (read-process-output-max (* 1024 1024))
  (gc-cons-threshold (* 100 1024 1024))
  (inhibit-startup-screen t)
  (display-line-numbers-type t)
  (custom-safe-themes t)
  :config
  (add-to-list 'default-frame-alist `(font . ,andi/theme-mono-font))
  (tool-bar-mode 0)
  (menu-bar-mode 0)
  (scroll-bar-mode 0)
  (global-display-line-numbers-mode 1)
  (global-hl-line-mode 1)

  (defun duplicate-line ()
    "Duplicate current line."
    (interactive)
    (let ((column (- (point) (line-beginning-position)))
          (line (let ((s (thing-at-point 'line t)))
                  (if s (string-remove-suffix "\n" s) ""))))
      (move-end-of-line 1)
      (newline)
      (insert line)
      (move-beginning-of-line 1)
      (forward-char column)))

  :bind ("C-," . duplicate-line))

(use-package saveplace
  :config
  (save-place-mode 1))

(use-package recentf
  :config
  (recentf-mode 1))

(use-package savehist
  :config
  (savehist-mode 1))

(use-package hideshow
  :hook (prog-mode . hs-minor-mode))

;; THEME & VISUALS
(use-package gruvbox-theme
  :config
  (load-theme 'gruvbox-dark-hard t)
  (set-face-background 'hl-line andi/theme-hl-line))

(use-package indent-bars
  :hook (prog-mode . indent-bars-mode))

;; COMPLETION & NAVIGATION
(use-package vertico
  :init
  (vertico-mode 1))

(use-package orderless
  :custom
  (completion-styles '(orderless basic)))

(use-package marginalia
  :init
  (marginalia-mode 1))

(use-package corfu
  :custom
  (corfu-auto nil)
  :init
  (global-corfu-mode 1))

(use-package projectile
  :init
  (projectile-mode 1))

(use-package yasnippet
  :init
  (yas-global-mode 1))

(use-package move-text
  :bind (("M-p" . move-text-up)
         ("M-n" . move-text-down)))

;; FORMATTING, DIRENV & LSP
(use-package apheleia
  :init
  (apheleia-global-mode 1))

;; Adapted from ty@tjll.net (Copyright © 2012-2026):
;; https://blog.tjll.net/asynchronous-emacs-direnv-devshells/
(use-package envrc
  :defines (envrc--running envrc--status envrc-global-mode envrc-mode)
  :functions (envrc--apply envrc--find-env-dir)
  :config
  (envrc-global-mode 1)

  ;; Defer functions that need the devshell's exec-path (eglot-ensure,
  ;; racket-xp-mode) until envrc finishes loading, with a modeline indicator.
  (defface andi/direnv-defer-waiting-face
    '((t :inherit warning))
    "Face used for the modeline indicator while envrc is loading."
    :group 'envrc)

  (defvar-local andi/direnv-defer--fns nil
    "Functions to fire once envrc has finished applying the environment.")

  (defun andi/direnv-defer--maybe (original-fn)
    "Call ORIGINAL-FN now, or defer it until envrc finishes loading."
    (if (and (or (bound-and-true-p envrc-global-mode)
                 (bound-and-true-p envrc-mode))
             (or (bound-and-true-p envrc--running)
                 (and (envrc--find-env-dir)
                      (not (member envrc--status '(on denied error))))))
        (push original-fn andi/direnv-defer--fns)
      (funcall original-fn)))

  (defun andi/direnv-defer--eglot-ensure (original-fn)
    "If envrc is active and still loading, defer ORIGINAL-FN."
    (andi/direnv-defer--maybe original-fn))

  (defun andi/direnv-defer--racket-xp-mode (original-fn &rest args)
    "If envrc is active and still loading, defer ORIGINAL-FN with ARGS."
    (andi/direnv-defer--maybe (lambda () (apply original-fn args))))

  (defun andi/direnv-defer--flush (buf &optional result)
    "Fire the deferred functions for BUF once envrc applies the environment."
    (when (and (buffer-live-p buf)
               (not (eq result 'running)))
      (with-current-buffer buf
        (dolist (fn (nreverse andi/direnv-defer--fns))
          (funcall fn))
        (setq andi/direnv-defer--fns nil))))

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
    :group 'envrc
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

  (andi/direnv-defer-mode 1))

(use-package eglot
  :functions (eglot-format-buffer eglot-managed-p)
  :hook (prog-mode . (lambda ()
                       (unless (derived-mode-p 'racket-mode)
                         (eglot-ensure)))))

;; LANGUAGES
;; eglot starts rust-analyzer and apheleia runs rustfmt for `rust-ts-mode' by
;; default, both from the `rust' environment through envrc.
(use-package rust-ts-mode
  :mode "\\.rs\\'")

(use-package nix-mode
  :defer t)

(use-package haskell-mode
  :defer t)

(use-package racket-mode
  :defer t)

;; MEOW
(use-package meow
  :defines (meow-cheatsheet-layout meow-cheatsheet-layout-qwerty)
  :functions (apheleia-format-buffer
              eglot-format-buffer
              eglot-managed-p
              meow-global-mode
              meow-kill
              meow-leader-define-key
              meow-line
              meow-motion-define-key
              meow-normal-define-key)
  :config
  (defun andi/format-buffer ()
    "Format the current buffer with Eglot, or Apheleia when Eglot is inactive."
    (interactive)
    (if (and (fboundp 'eglot-managed-p) (eglot-managed-p))
        (eglot-format-buffer)
      (call-interactively #'apheleia-format-buffer)))

  (defun andi/meow-select-to-buffer-end ()
    (interactive)
    (push-mark (point) t t)
    (goto-char (point-max)))

  (defun andi/meow-select-to-buffer-start ()
    (interactive)
    (push-mark (point) t t)
    (goto-char (point-min)))

  (defun andi/meow-kill-line ()
    (interactive)
    (meow-line 1)
    (meow-kill))

  (defun andi/indent ()
    (interactive)
    (if (region-active-p)
        (indent-rigidly (region-beginning) (region-end) tab-width)
      (indent-rigidly (line-beginning-position) (line-end-position) tab-width)))

  (defun andi/unindent ()
    (interactive)
    (if (region-active-p)
        (indent-rigidly (region-beginning) (region-end) (- tab-width))
      (indent-rigidly (line-beginning-position) (line-end-position) (- tab-width))))

  (defun meow-setup ()
    (setq meow-cheatsheet-layout meow-cheatsheet-layout-qwerty)
    (meow-motion-define-key
     '("j" . meow-next)
     '("k" . meow-prev)
     '("<escape>" . ignore))
    (meow-leader-define-key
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
     '("1" . meow-expand-1)
     '("2" . meow-expand-2)
     '("3" . meow-expand-3)
     '("4" . meow-expand-4)
     '("5" . meow-expand-5)
     '("6" . meow-expand-6)
     '("7" . meow-expand-7)
     '("8" . meow-expand-8)
     '("9" . meow-expand-9)
     '("-" . negative-argument)
     '(";" . meow-reverse)
     '("," . meow-inner-of-thing)
     '("." . meow-bounds-of-thing)
     '("[" . meow-beginning-of-thing)
     '("]" . meow-end-of-thing)
     '("g g" . meow-goto-line)
     '("g j" . end-of-buffer)
     '("g k" . beginning-of-buffer)
     '("G j" . andi/meow-select-to-buffer-end)
     '("G k" . andi/meow-select-to-buffer-start)
     '(":" . execute-extended-command)
     '("n" . meow-search)
     '("/" . meow-visit)
     '("v" . next-error)
     '("V" . previous-error)
     '("z" . other-window)
     '("Q" . split-window-right)
     '("M" . delete-window)
     '("h" . meow-left)
     '("H" . meow-left-expand)
     '("j" . meow-next)
     '("J" . meow-next-expand)
     '("k" . meow-prev)
     '("K" . meow-prev-expand)
     '("l" . meow-right)
     '("L" . meow-right-expand)
     '("w" . meow-mark-word)
     '("W" . meow-next-word)
     '("x" . andi/meow-kill-line)
     '("X" . meow-line)
     '("y" . meow-save)
     '("Y" . meow-sync-grab)
     '("u" . meow-undo)
     '("U" . undo-redo)
     '("b" . meow-back-word)
     '("B" . meow-grab)
     '("r" . meow-replace)
     '("R" . meow-swap-grab)
     '("t" . meow-till)
     '("f" . meow-find)
     '("o" . meow-block)
     '("O" . meow-to-block)
     '("a" . meow-append)
     '("A" . meow-open-below)
     '("i" . meow-insert)
     '("I" . meow-open-above)
     '("p" . meow-yank)
     '("c" . meow-change)
     '("d" . meow-kill)
     '("D" . meow-delete)
     '("m" . meow-join)
     '("s" . meow-pop-selection)
     '("<" . andi/unindent)
     '(">" . andi/indent)
     '("%" . mark-whole-buffer)
     '("q" . andi/format-buffer)
     '("F" . split-window-below)
     '("'" . repeat)
     '("<escape>" . ignore)))

  (meow-setup)
  (meow-global-mode 1))

(unless noninteractive
  (when custom-file
    (load custom-file t)))
