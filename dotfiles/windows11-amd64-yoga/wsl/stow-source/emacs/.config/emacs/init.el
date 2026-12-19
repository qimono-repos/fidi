;;; init.el --- Evil Emacs for the Yoga WSL Arch userland -*- lexical-binding: t; -*-

;; No mail setup. Do not load Gnus, Rmail, or Mu4e.
;; Emacs replaces a nil address with the local hostname, which is what opens
;; the mail prompt. An empty string is not a mailbox and stops that prompt.
(setq user-mail-address ""
      user-full-name "qi")

(setq inhibit-startup-screen t
      inhibit-startup-message t
      ring-bell-function #'ignore
      make-backup-files t
      backup-directory-alist `(("." . ,(expand-file-name "~/.cache/emacs/backups/")))
      auto-save-file-name-transforms `((".*" ,(expand-file-name "~/.cache/emacs/autosave/") t))
      custom-file (expand-file-name "~/.cache/emacs/custom.el"))

(dolist (dir '("~/.cache/emacs/backups/" "~/.cache/emacs/autosave/"))
  (make-directory (expand-file-name dir) t))

(when (file-exists-p custom-file)
  (load custom-file :noerror))

(menu-bar-mode -1)
(when (fboundp 'tool-bar-mode) (tool-bar-mode -1))
(when (fboundp 'scroll-bar-mode) (scroll-bar-mode -1))

;; Evil comes from the Guix package emacs-evil. Do not install packages into
;; this directory: it is a symlink into the git repo.
(require 'evil)
(evil-mode 1)

(when (not (display-graphic-p))
  (xterm-mouse-mode 1))

;;; init.el ends here
