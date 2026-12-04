;;; site-start.el --- Start Rapture early  -*- lexical-binding:t -*-

;; Copyright (C) 2026 Roman Gonzalez

;; Author: Roman Gonzalez <antrophic@roman-gonzalez.info>
;; SPDX-License-Identifier: GPL-3.0-or-later

;; This file is free software: you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published
;; by the Free Software Foundation, either version 3 of the License,
;; or (at your option) any later version.
;;
;; This file is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.
;;
;; You should have received a copy of the GNU General Public License
;; along with this file.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; Load Rapture before startup hooks run.
;; The launcher suppresses user init files to isolate GNU Emacs settings.
;; A command-line load would run too late for Rapture's after-init hooks.

;;; Code:

(require 'package)

(declare-function evil-insert-state "evil-states" (&optional arg) t)

(defun rapture-neomacs--load-configuration ()
  "Load Rapture early enough to register its startup hooks."
  (package-initialize)
  (load "default" nil t))

(when (getenv "RAPTURE_NEOMACS_STARTUP")
  (add-hook 'before-init-hook #'rapture-neomacs--load-configuration)
  (with-eval-after-load 'evil
    ;; The minibuffer inherits Evil normal state in Neoemacs.
    (add-hook 'minibuffer-setup-hook #'evil-insert-state t)))

;;; _
(provide 'rapture-neomacs-startup)
;; Local Variables:
;; indent-tabs-mode: nil
;; End:
;;; site-start.el ends here
