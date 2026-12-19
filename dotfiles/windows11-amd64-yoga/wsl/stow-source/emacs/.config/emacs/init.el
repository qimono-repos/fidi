;;; init.el --- Evil Emacs for the Yoga WSL Arch userland -*- lexical-binding: t; -*-

;; No mail setup. Leave user-mail-address unset on purpose, and do not load
;; Gnus, Rmail, or Mu4e. Those are what pop up and ask for an email identity.
(setq user-mail-address nil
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

(require 'package)
(setq package-archives
      '(("gnu" . "https://elpa.gnu.org/packages/")
        ("nongnu" . "https://elpa.nongnu.org/nongnu/")
        ("melpa" . "https://melpa.org/packages/")))
(package-initialize)

(unless (package-installed-p 'evil)
  (package-refresh-contents)
  (package-install 'evil))

(require 'evil)
(evil-mode 1)

(when (not (display-graphic-p))
  (xterm-mouse-mode 1))

;;; init.el ends here
