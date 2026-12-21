;;; host.el --- Description -*- lexical-binding: t; -*-
;;
;; Copyright (C) 2026 Sam Wolfs
;;
;; Author: Sam Wolfs <be.samwolfs@gmail.com>
;; Maintainer: Sam Wolfs <be.samwolfs@gmail.com>
;; Created: December 21, 2026
;; Modified: December 21, 2026
;; Version: 0.0.1
;; Keywords: abbrev bib c calendar comm convenience data docs emulations extensions faces files frames games hardware help hypermedia i18n internal languages lisp local maint mail matching mouse multimedia news outlines processes terminals tex tools unix vc wp
;; Homepage: https://github.com/SamWolfs/dotfiles
;; Package-Requires: ((emacs "24.3"))
;;
;; This file is not part of GNU Emacs.
;;
;;; Commentary:
;;
;;  Description
;;
;;; Code:

(setq org-directory (file-truename "~/dev/org/")
      org-roam-directory (file-truename "~/dev/org/roam")
      org-roam-dailies-directory "dailies/")

(provide 'host)
;;; host.el ends here
