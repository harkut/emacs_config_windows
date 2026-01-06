;;; early-init.el
;;; early-init.el --- Early initialization for Windows -*- lexical-binding: t; coding: utf-8; -*-

;; Настройки кодировок
(setq locale-coding-system 'utf-8)
(set-default-coding-systems 'utf-8)
(prefer-coding-system 'utf-8)

;; Устанавливаем язык для Windows
(when (eq system-type 'windows-nt)
  (set-language-environment "Russian")
  (setq system-messages-locale "ru_RU")
  (setq system-time-locale "ru_RU"))

;; Оптимизация производительности
(setq gc-cons-threshold most-positive-fixnum)
(setq gc-cons-percentage 0.6)

(add-hook 'emacs-startup-hook
          (lambda ()
            (setq gc-cons-threshold (* 50 1024 1024)
                  gc-cons-percentage 0.1)))

;; Минималистичный интерфейс
(push '(menu-bar-lines . 0) default-frame-alist)
(push '(tool-bar-lines . 0) default-frame-alist)
(push '(vertical-scroll-bars) default-frame-alist)
(setq inhibit-startup-screen t
      inhibit-startup-message t
      inhibit-startup-echo-area-message t
      initial-major-mode 'fundamental-mode)

;; Ускоряем отрисовку
(setq frame-inhibit-implied-resize t)
(setq frame-resize-pixelwise t)

;; Увеличиваем буфер для вывода подпроцессов
(setq read-process-output-max (* 1024 1024))

;; Временно отключаем обработчики имен файлов
(defvar file-name-handler-alist-original file-name-handler-alist)
(setq file-name-handler-alist nil)

(add-hook 'emacs-startup-hook
          (lambda ()
            (setq file-name-handler-alist file-name-handler-alist-original)))

;; Отключаем раннюю инициализацию package.el
(setq package-enable-at-startup nil)

;;; early-init.el ends here