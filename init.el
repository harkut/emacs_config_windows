
;; -*- coding: utf-8; -*-
;;; init.el

;;; Code:
(require 'cl-lib)  ;; Важно: добавляем поддержку Common Lisp функций

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; 0. Безопасность и производительность
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
(setq debug-on-error t)
(message "Начинаем загрузку конфигурации...")

;; Ускорение package.el: отключаем проверки и обновления при старте
(setq package-check-signature nil
      package-archive-check-signature nil
      package-enable-at-startup nil
      package-update-contents-and-compile nil)

;; Блокировать проверку архивов при каждом запуске
(defvar my/package-archives-checked nil)
(unless my/package-archives-checked
  (setq my/package-archives-checked t)
  (package-refresh-contents t))

;; Ускорение use-package
(setq use-package-enable-imenu-support t
      use-package-verbose nil
      use-package-minimum-reported-time 0.1)

;; Ускорение file-name-handler-alist (кэширование путей)
(defvar my/file-name-handler-alist-original file-name-handler-alist)
(setq file-name-handler-alist nil)
(add-hook 'emacs-startup-hook
          (lambda ()
            (setq file-name-handler-alist my/file-name-handler-alist-original)))

;; Отдельный файл для настроек GUI
(setq custom-file (locate-user-emacs-file "custom-vars.el"))
(load custom-file 'noerror 'nomessage)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; 0.1 Система ручной установки пакетов с авто-загрузкой (ИСПРАВЛЕНА)
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Основной путь для ручных пакетов
(defconst my-manual-packages-dir
  (expand-file-name "manual-packages" user-emacs-directory)
  "Директория для пакетов, установленных вручную.")

;; Создаем директорию, если ее нет
(unless (file-exists-p my-manual-packages-dir)
  (make-directory my-manual-packages-dir t))

;; Функция для добавления всех поддиректорий в load-path
(defun add-subdirs-to-load-path (parent-dir)
  "Добавляет все поддиректории PARENT-DIR в load-path."
  (let ((default-directory parent-dir))
    (when (file-directory-p parent-dir)
      (setq load-path
            (append
             (mapcar 'expand-file-name
                     (cl-remove-if-not
                      'file-directory-p
                      (directory-files parent-dir t "^[^.]")))
             load-path)))))

;; Добавляем все поддиректории manual-packages в load-path
(add-subdirs-to-load-path my-manual-packages-dir)

;; Проверка доступности git (Windows)
(defun my/git-available-p ()
  "Проверяет, доступен ли git для клонирования репозиториев."
  (or (executable-find "git")
      (executable-find "git.exe")
      (locate-file "git.exe" exec-path)
      (locate-file "git" exec-path)))

;; Исправленная функция преобразования URL
(defun my/github-url-to-git (url)
  "Преобразует URL GitHub в формат для git clone."
  (cond
   ((string-match-p "\\.git$" url) url)
   ((string-match "github\\.com" url) (concat url ".git"))
   (t url)))

;; Проверка, правильно ли распакован пакет
(defun my/check-package-unpacked (pkg-dir)
  "Проверяет, правильно ли распакован пакет в PKG-DIR."
  (when (file-directory-p pkg-dir)
    (let ((files (directory-files pkg-dir t "^[^.]")))
      (or (cl-find-if (lambda (f) (string-match "\\.el$" (file-name-nondirectory f))) files)
          (cl-find-if (lambda (f) (file-directory-p f)) files)))))

;; ИСПРАВЛЕННАЯ функция поиска основного el-файла в пакете
(defun my/find-main-el-file (pkg-dir)
  "Находит основной .el файл в директории пакета."
  (let ((el-files (directory-files pkg-dir t "\\.el$")))
    (or (cl-find-if (lambda (f)
                      (string-match (concat "^" (file-name-nondirectory pkg-dir) "\\.el$")
                                    (file-name-nondirectory f)))
                    el-files)
        (cl-find-if (lambda (f)
                      (string-match (concat "^" (replace-regexp-in-string "-mode$" ""
                                                                          (file-name-nondirectory pkg-dir)) "\\.el$")
                                    (file-name-nondirectory f)))
                    el-files)
        (car el-files))))

;; ИСПРАВЛЕННАЯ: Автоматическая загрузка пакета с GitHub
(defun my/download-package-from-github (pkg-name github-url)
  "Загружает пакет с GitHub в manual-packages."
  (let* ((pkg-str (symbol-name pkg-name))
         (target-dir (expand-file-name pkg-str my-manual-packages-dir))
         (git-url (my/github-url-to-git github-url))
         (success nil))

    ;; 1. Проверка git
    (if (my/git-available-p)
        ;; 2. Если пакет уже существует, возвращаем успех
        (if (file-exists-p target-dir)
            (progn
              (message "Пакет %s уже существует в manual-packages" pkg-str)
              (setq success t))
          ;; 3. Попытка клонирования
          (progn
            (message "Загрузка пакета %s с GitHub..." pkg-str)
            (let* ((default-directory my-manual-packages-dir)
                   (command (format "git clone --depth 1 --quiet %s %s" git-url pkg-str))
                   (result (shell-command command)))

              (if (zerop result)
                  (progn
                    (message "Пакет %s успешно загружен" pkg-str)
                    ;; Проверяем распаковку и добавляем путь
                    (when (my/check-package-unpacked target-dir)
                      (add-to-list 'load-path target-dir)
                      (setq success t))
                    (setq success t))
                (message "Ошибка загрузки пакета %s: код возврата %d" pkg-str result)
                (setq success nil)))))
      ;; Git не доступен
      (message "Git не найден! Не могу загрузить пакет %s" pkg-str)
      (setq success nil))

    ;; 4. Возвращаем результат
    success))

;; ИСПРАВЛЕННАЯ: Улучшенная функция загрузки пакета с GitHub (без git clone)
(defun my/download-package-direct (pkg-name github-url)
  "Загружает пакет напрямую с GitHub (без git clone)."
  (let* ((pkg-str (symbol-name pkg-name))
         (target-dir (expand-file-name pkg-str my-manual-packages-dir))
         (archive-url (concat github-url "/archive/main.zip"))
         (temp-file (expand-file-name (format "%s-main.zip" pkg-str) temporary-file-directory))
         (success nil))

    (message "Прямая загрузка пакета %s..." pkg-str)

    (condition-case err
        (progn
          ;; Скачиваем архив
          (url-copy-file archive-url temp-file t)

          ;; Создаем директорию
          (make-directory target-dir t)

          ;; Распаковываем архив (Windows-совместимый)
          (let ((default-directory target-dir))
            (if (eq system-type 'windows-nt)
                (shell-command (format "powershell -command \"Expand-Archive -Path '%s' -DestinationPath '.' -Force\""
                                       (replace-regexp-in-string "/" "\\\\" temp-file)))
              (shell-command (format "unzip -q -o %s" temp-file))))

          ;; Удаляем временный файл
          (delete-file temp-file)

          ;; Перемещаем файлы из поддиректории
          (let ((subdir (expand-file-name (format "%s-main" pkg-str) target-dir)))
            (when (file-directory-p subdir)
              (dolist (file (directory-files subdir t "^[^.]"))
                (unless (member (file-name-nondirectory file) '("." ".."))
                  (rename-file file target-dir t)))
              (delete-directory subdir)))

          ;; Проверяем наличие .el файлов
          (if (my/check-package-unpacked target-dir)
              (progn
                (message "Пакет %s успешно загружен напрямую" pkg-str)
                (add-to-list 'load-path target-dir)
                (setq success t))
            (progn
              (message "Пакет %s загружен, но не содержит .el файлов" pkg-str)
              (setq success nil)))
          success)

      (error
       ;; Пробуем скачать с ветки master
       (condition-case err2
           (progn
             (setq archive-url (concat github-url "/archive/master.zip"))
             (setq temp-file (expand-file-name (format "%s-master.zip" pkg-str) temporary-file-directory))

             (url-copy-file archive-url temp-file t)
             (make-directory target-dir t)

             (let ((default-directory target-dir))
               (if (eq system-type 'windows-nt)
                   (shell-command (format "powershell -command \"Expand-Archive -Path '%s' -DestinationPath '.' -Force\""
                                          (replace-regexp-in-string "/" "\\\\" temp-file)))
                 (shell-command (format "unzip -q -o %s" temp-file))))

             (delete-file temp-file)

             (let ((subdir (expand-file-name (format "%s-master" pkg-str) target-dir)))
               (when (file-directory-p subdir)
                 (dolist (file (directory-files subdir t "^[^.]"))
                   (unless (member (file-name-nondirectory file) '("." ".."))
                     (rename-file file target-dir t)))
                 (delete-directory subdir)))

             (if (my/check-package-unpacked target-dir)
                 (progn
                   (message "Пакет %s успешно загружен напрямую (master)" pkg-str)
                   (add-to-list 'load-path target-dir)
                   (setq success t))
               (progn
                 (message "Пакет %s загружен, но не содержит .el файлов" pkg-str)
                 (setq success nil)))
             success)

         (error
          (message "Ошибка прямой загрузки %s: %s" pkg-str err2)
          (setq success nil)))))))

;; ИСПРАВЛЕННАЯ: Универсальная функция загрузки пакета
(defun my/ensure-package (pkg-name &optional github-url custom-load-file)
  "Универсальная функция загрузки пакета с авто-загрузкой с GitHub."

  (let* ((pkg-symbol pkg-name)
         (pkg-str (symbol-name pkg-name))
         (pkg-dir (expand-file-name pkg-str my-manual-packages-dir))
         (manual-path (expand-file-name (or custom-load-file (concat pkg-str ".el")) pkg-dir))
         (success nil))

    ;; 1. Пытаемся установить через package.el
    (unless (or (package-installed-p pkg-symbol) (featurep pkg-symbol))
      (condition-case err
          (progn
            (package-install pkg-symbol)
            (message "Пакет %s установлен через package.el" pkg-str)
            (setq success t))
        (error
         (message "Не удалось установить %s через package.el: %s" pkg-str err)
         (setq success nil))))

    ;; 2. Если пакет не установлен, пробуем загрузить из manual-packages
    (unless (or success (package-installed-p pkg-symbol) (featurep pkg-symbol))

      ;; Если пакета нет в manual-packages, пробуем скачать
      (unless (file-exists-p pkg-dir)
        (when github-url
          ;; Сначала пробуем через git clone
          (if (my/git-available-p)
              (setq success (my/download-package-from-github pkg-name github-url))
            ;; Если git не доступен, пробуем прямую загрузку
            (setq success (my/download-package-direct pkg-name github-url)))))

      ;; Теперь проверяем снова
      (when (file-exists-p pkg-dir)
        ;; Добавляем директорию пакета в load-path
        (unless (member pkg-dir load-path)
          (add-to-list 'load-path pkg-dir))

        ;; Ищем основной .el файл
        (let ((main-el-file (my/find-main-el-file pkg-dir)))
          (if main-el-file
              (condition-case err
                  (progn
                    (load main-el-file nil t)
                    (message "Пакет %s загружен из %s" pkg-str main-el-file)
                    (setq success t))
                (error
                 (message "Ошибка загрузки %s: %s" pkg-str err)
                 (setq success nil)))
            (message "Не найден основной .el файл в пакете %s" pkg-str)
            (setq success nil)))))

    ;; 3. Если пакет все еще не загружен, показываем инструкцию
    (unless (or success (package-installed-p pkg-symbol) (featurep pkg-symbol))
      ;; Если есть URL, предлагаем загрузить вручную
      (when github-url
        (message (concat "\nПакет %s не найден!\n"
                         "Для автоматической загрузки убедитесь, что git установлен.\n"
                         "Или установите вручную:\n"
                         "1. Скачайте с GitHub: %s\n"
                         "2. Распакуйте в: %s\n"
                         "3. Перезапустите Emacs")
                 pkg-str github-url pkg-dir)))

    ;; 4. Возвращаем успешность загрузки
    (or success (package-installed-p pkg-symbol) (featurep pkg-symbol))))

;; Функция для массовой загрузки пакетов с авто-загрузкой
(defun my/ensure-packages (package-list)
  "Загружает несколько пакетов из списка с авто-загрузкой."
  (dolist (pkg-spec package-list)
    (let ((pkg-name (car pkg-spec))
          (github-url (cadr pkg-spec))
          (load-file (caddr pkg-spec)))
      (my/ensure-package pkg-name github-url load-file))))

;; Функция для принудительного обновления всех пакетов
(defun my/update-all-packages ()
  "Обновляет все пакеты из manual-packages."
  (interactive)
  (unless (my/git-available-p)
    (error "Git не найден! Установите git для обновления пакетов."))

  (let ((default-directory my-manual-packages-dir)
        (updated 0))
    (dolist (dir (directory-files my-manual-packages-dir t "^[^.]"))
      (when (file-directory-p dir)
        (let ((default-directory dir))
          (when (file-exists-p ".git")
            (message "Обновление %s..." (file-name-nondirectory dir))
            (when (zerop (shell-command "git pull --rebase --quiet"))
              (setq updated (1+ updated)))))))
    (message "Обновлено %d пакетов" updated)))

;; Функция для загрузки отсутствующих пакетов
(defun my/download-missing-packages ()
  "Загружает все отсутствующие пакеты из my/core-packages."
  (interactive)
  (let ((missing-count 0))
    (dolist (pkg-spec my/core-packages)
      (let ((pkg-name (car pkg-spec))
            (github-url (cadr pkg-spec))
            (pkg-dir (expand-file-name (symbol-name (car pkg-spec))
                                       my-manual-packages-dir)))
        (unless (file-exists-p pkg-dir)
          (if (my/git-available-p)
              (when (my/download-package-from-github pkg-name github-url)
                (setq missing-count (1+ missing-count)))
            (when (my/download-package-direct pkg-name github-url)
              (setq missing-count (1+ missing-count)))))))
    (message "Загружено %d отсутствующих пакетов" missing-count)))

;; Функция для очистки папки manual-packages
(defun my/clean-manual-packages ()
  "Удаляет все пакеты из manual-packages."
  (interactive)
  (when (yes-or-no-p "Удалить ВСЕ пакеты из manual-packages?")
    (let ((default-directory my-manual-packages-dir))
      (dolist (dir (directory-files my-manual-packages-dir t "^[^.]"))
        (when (file-directory-p dir)
          (delete-directory dir t)))
      (message "Папка manual-packages очищена"))))

;; Функция для исправления структуры пакета
(defun my/fix-package-structure (pkg-name)
  "Исправляет структуру пакета, если она неправильная."
  (interactive "SPackage name: ")
  (let* ((pkg-str (symbol-name pkg-name))
         (pkg-dir (expand-file-name pkg-str my-manual-packages-dir))
         (el-files (directory-files pkg-dir t "\\.el$")))

    (when (file-directory-p pkg-dir)
      ;; Если есть поддиректория с именем пакета, перемещаем файлы
      (let ((subdir (expand-file-name pkg-str pkg-dir)))
        (when (and (file-directory-p subdir)
                   (not (equal pkg-dir subdir)))
          (message "Исправление структуры пакета %s..." pkg-str)
          (dolist (file (directory-files subdir t "^[^.]"))
            (unless (member (file-name-nondirectory file) '("." ".."))
              (rename-file file pkg-dir t)))
          (delete-directory subdir)
          (message "Структура пакета %s исправлена" pkg-str))))))

;; Функция для проверки и исправления проблемных пакетов
(defun my/fix-problematic-packages ()
  "Проверяет и исправляет структуру проблемных пакетов."
  (interactive)
  (dolist (pkg-spec my/core-packages)
    (let ((pkg-name (car pkg-spec))
          (pkg-dir (expand-file-name (symbol-name (car pkg-spec))
                                     my-manual-packages-dir)))
      (when (file-exists-p pkg-dir)
        (my/fix-package-structure pkg-name)))))

;; ИСПРАВЛЕННЫЙ список пакетов для загрузки (с правильными URL)
(setq my/core-packages
      '((use-package "https://github.com/jwiegley/use-package")
        (helm "https://github.com/emacs-helm/helm")
        (which-key "https://github.com/justbur/emacs-which-key")
        (yasnippet "https://github.com/joaotavora/yasnippet")
        (company "https://github.com/company-mode/company-mode")
        (slime "https://github.com/slime/slime")
        (slime-company "https://github.com/anwyn/slime-company")
        (highlight-parentheses "https://github.com/emacsmirror/highlight-parentheses")
        (rainbow-delimiters "https://github.com/Fanael/rainbow-delimiters")
        (paredit "https://github.com/emacsmirror/paredit")
        (lispy "https://github.com/abo-abo/lispy")
        (lisp-extra-font-lock "https://github.com/Lindydancer/lisp-extra-font-lock")
        (zoutline "https://github.com/abo-abo/zoutline")
        (undo-tree "https://github.com/emacsmirror/undo-tree")
        (flycheck "https://github.com/flycheck/flycheck")
        (projectile "https://github.com/bbatsov/projectile")
        (magit "https://github.com/magit/magit")
        (counsel "https://github.com/abo-abo/swiper")
        (all-the-icons "https://github.com/domtronn/all-the-icons.el")
        (dashboard "https://github.com/emacs-dashboard/emacs-dashboard")))
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; 1. Система пакетов
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
(require 'package)
(setq package-archives '(("gnu"   . "https://elpa.gnu.org/packages/")
                         ("nongnu" . "https://elpa.nongnu.org/nongnu/")))

;; Инициализация без спроса
(package-initialize)
(unless package-archive-contents
  (package-refresh-contents))

;; Загружаем все пакеты с авто-загрузкой
(my/ensure-packages my/core-packages)

;; Настраиваем use-package
(setq use-package-always-ensure nil
      use-package-verbose nil
      use-package-expand-minimally t)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; 2. Helm (Интерфейс и Навигация)
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
(use-package helm
  :demand t
  :init
  (helm-mode 1)
  :bind (("M-x" . helm-M-x)
         ("C-x C-f" . helm-find-files)
         ("C-x b" . helm-mini)
         ("C-x r b" . helm-filtered-bookmarks))
  :custom
  ;; Исправление переключения раскладки
  (helm-ff-keep-default-completion t)
  (helm-ff-input-method-verbose-flag nil)
  (helm-ff-input-method-except-insert-state t)
  (helm-ff-input-method 'russian-computer)

  ;; Другие настройки
  (helm-ff-auto-update-initial-value nil)
  (helm-find-files-ignore-thing-at-point t)
  (helm-split-window-inside-p nil)
  (helm-ff-transformer-show-only-basename nil)
  (helm-buffer-max-length 50)
  (helm-display-header-line nil)
  (helm-ff-search-library-in-sexp t)
  (helm-ff-file-name-history-use-recentf t)

  ;; Настройки для Windows
  (when (eq system-type 'windows-nt)
    (setq helm-ff-transformer-show-only-basename nil
          helm-ff-file-name-history-use-recentf t
          helm-ff-skip-boring-files t))

  :config
  ;; Функция для корректной работы input-method в Helm
  (defun my/helm-setup-input-method ()
    "Настраивает input-method для Helm."
    (setq-local default-input-method 'russian-computer)
    (when (eq system-type 'windows-nt)
      (set-input-method 'russian-computer)))

  (add-hook 'helm-before-initialize-hook 'my/helm-setup-input-method)

  ;; Переключение раскладки по Ctrl-/
  (define-key helm-map (kbd "C-/") 'toggle-input-method)
  (define-key helm-find-files-map (kbd "C-/") 'toggle-input-method)

  ;; Дополнительные привязки для удобства
  (define-key helm-map (kbd "<tab>") 'helm-execute-persistent-action)
  (define-key helm-map (kbd "C-i") 'helm-execute-persistent-action)
  (define-key helm-map (kbd "C-z") 'helm-select-action))

;; which-key для подсказок по клавишам
(use-package which-key
  :demand t
  :config
  (which-key-mode)
  (setq which-key-idle-delay 0.3
        which-key-show-remaining-keys t
        which-key-sort-order 'which-key-key-order-alpha
        which-key-side-window-location 'bottom
        which-key-side-window-max-height 0.25)

  ;; Специальные настройки для Windows
  (when (eq system-type 'windows-nt)
    (setq which-key-sort-order 'which-key-prefix-then-key-order))

  ;; Привязка для быстрого показа справки
  :bind (("C-h C-k" . which-key-show-top-level)))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; 3. Ядро Emacs и Интерфейс
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
(use-package emacs
  :init
  ;; Базовые настройки
  (setq user-full-name "harkut"
        user-mail-address "yanovets.vasya@gmail.com"
        inhibit-startup-screen t
        ring-bell-function 'ignore
        column-number-mode t
        indent-tabs-mode nil
        tab-width 2
        save-place-mode t)

  ;; Настройки шрифта для Windows
  (when (eq system-type 'windows-nt)
    (set-frame-font "Consolas-11" nil t)
    (add-to-list 'default-frame-alist '(font . "Consolas-11"))
    (set-fontset-font t 'cyrillic (font-spec :family "Consolas")))

  :config
  ;; Упрощённые yes/no
  (fset 'yes-or-no-p 'y-or-n-p)

  ;; Отключение GUI элементов
  (tool-bar-mode -1)
  (menu-bar-mode -1)
  (tooltip-mode -1)
  (scroll-bar-mode -1)

  ;; Удаление пробелов в конце строк
  (add-hook 'before-save-hook 'delete-trailing-whitespace)

  ;; Режим подсветки парных скобок
  (show-paren-mode 1)
  (setq show-paren-delay 0))

;; ;; Восстановление сессии (открытые файлы, курсоры)
;; (use-package desktop
;;   :ensure nil
;;   :config
;;   (desktop-save-mode 1)
;;   (setq desktop-dirname ".")           ; Сохранять десктоп в папке запуска
;;   (setq desktop-path '("."))           ; Искать десктоп только в текущей папке
;;   (setq desktop-save t)                ; Сохранять автоматически без вопросов
;;   (setq desktop-load-locked-desktop t) ; Грузить, даже если есть lock-файл
;;   (setq desktop-restore-eager 10)     ; Восстанавливать первые 10 буферов сразу
;;   (setq desktop-files-not-to-save "\\(^/[^/:]*:\\|(ftp)$\\|\\.git/\\)"))

;; Перемещение между окнами
(use-package windmove
  :ensure nil
  :config (windmove-default-keybindings 'M))

;; Выделение заменяет текст
(use-package delsel
  :ensure nil
  :config (delete-selection-mode t))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; 4. Кодировки (Windows-1251 и UTF-8)
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
(use-package mule
  :ensure nil
  :config
  ;; Явно указываем кодировку для Windows
  (prefer-coding-system 'utf-8)
  (set-language-environment 'utf-8)
  (set-default-coding-systems 'utf-8)
  (set-terminal-coding-system 'utf-8)
  (set-keyboard-coding-system 'utf-8)
  (set-selection-coding-system 'utf-8)

  ;; Настройки для Windows
  (when (eq system-type 'windows-nt)
    (setq default-process-coding-system '(utf-8 . utf-8))
    (set-input-method 'russian-computer)
    (setq w32-unicode-filenames t)))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; 5. Ассоциации файлов для Lisp, Tcl и SKILL
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
(setq auto-mode-alist
      (append '(
                ;; Lisp и SKILL файлы Cadence
                ("\\.il\\'"    . lisp-mode)
		            ("\\.ilinit\\'"    . lisp-mode)
                ("\\.ils\\'"   . lisp-mode)
                ("\\.cdf\\'"   . lisp-mode)
                ("\\.bdf\\'"   . lisp-mode)
                ("\\.lef\\'"   . lisp-mode)
                ("\\.def\\'"   . lisp-mode)
                ("\\.lisp\\'"  . lisp-mode)
                ("\\.cl\\'"    . lisp-mode)
                ("\\.asd\\'"   . lisp-mode)
                ("\\.lsp\\'"   . lisp-mode)
                ("\\.fasl\\'"  . lisp-mode)
                ("\\.sexp\\'"  . lisp-mode)
                ;; Tcl - используем встроенный tcl-mode
                ("\\.tcl\\'"   . tcl-mode)
                ("\\.xdc\\'"   . tcl-mode)
                ("\\.cpf\\'"   . tcl-mode)
                ("\\.sdc\\'"   . tcl-mode))
              auto-mode-alist))
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; 6. Tcl Development (встроенный режим)
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
(use-package tcl
  :ensure nil
  :custom
  (tcl-indent-level 2)
  (tcl-continued-indent-level 4)
  :hook (tcl-mode . (lambda () (setq electric-indent-mode nil))))
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; 7. Lisp Development
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Настройки отступов для всех Lisp-режимов
(setq lisp-indent-offset 2
      lisp-body-indent 2
      lisp-loop-indent-subclauses t
      lisp-simple-loop-indentation 2
      lisp-indent-function 'common-lisp-indent-function)

;; Настройки для Emacs Lisp
(add-hook 'emacs-lisp-mode-hook
          (lambda ()
            (setq-local indent-tabs-mode nil
                        tab-width 2
                        lisp-indent-offset 2)
            (setq-local indent-line-function 'lisp-indent-line)))

;; Настройки для Common Lisp (через SLIME)
(add-hook 'lisp-mode-hook
          (lambda ()
            (setq-local indent-tabs-mode nil
                        tab-width 2
                        lisp-indent-offset 2)
            (setq-local indent-line-function 'lisp-indent-line)
            (setq-local lisp-indent-function 'common-lisp-indent-function)))

;; Настройки для Scheme (если используется)
(add-hook 'scheme-mode-hook
          (lambda ()
            (setq-local indent-tabs-mode nil
                        tab-width 2
                        lisp-indent-offset 2)
            (setq-local indent-line-function 'lisp-indent-line)))

;; Включение и настройка paredit для структурного редактирования
(use-package paredit
  :hook ((lisp-mode emacs-lisp-mode scheme-mode) . enable-paredit-mode)
  :config
  (setq paredit-space-for-delimiter-predicates
        '((lambda (endp delimiter) nil)))
  (setq paredit-mode-map (make-sparse-keymap))
  (define-key paredit-mode-map (kbd "C-M-f") 'paredit-forward)
  (define-key paredit-mode-map (kbd "C-M-b") 'paredit-backward)
  (define-key paredit-mode-map (kbd "C-M-u") 'paredit-backward-up)
  (define-key paredit-mode-map (kbd "C-M-d") 'paredit-forward-down))

;; Включение rainbow-delimiters для цветных скобок
(use-package rainbow-delimiters
  :hook ((lisp-mode emacs-lisp-mode scheme-mode) . rainbow-delimiters-mode)
  :custom
  (rainbow-delimiters-max-face-count 8)
  (rainbow-delimiters-outermost-only-face-color "#FF6B6B"))

;; Включение highlight-parentheses для подсветки парных скобок
(use-package highlight-parentheses
  :hook ((lisp-mode emacs-lisp-mode scheme-mode) . highlight-parentheses-mode)
  :custom
  (highlight-parentheses-colors '("#FF6B6B" "#4ECDC4" "#45B7D1" "#96CEB4"))
  (highlight-parentheses-background-colors nil))

;; Настройка lisp-extra-font-lock для улучшенной подсветки синтаксиса
(use-package lisp-extra-font-lock
  :hook ((lisp-mode emacs-lisp-mode) . lisp-extra-font-lock-mode)
  :config
  (setq lisp-extra-font-lock-globally t))

;; Настройка SLIME для Common Lisp
(when (my/ensure-package 'slime "https://github.com/slime/slime")
  (use-package slime
    :init
    (setq inferior-lisp-program "sbcl"  ; или clisp, ccl и т.д.
          slime-contribs '(slime-fancy slime-company)
          slime-autodoc-use-multiline-p t
          slime-complete-symbol-function 'slime-fuzzy-complete-symbol
          slime-complete-symbol*-function 'slime-fuzzy-complete-symbol)

    :config
    ;; Настройки отступов для SLIME
    (setq slime-indentation 'list-1
          slime-truncate-lines nil)

    ;; Автоматическое подключение к серверу Lisp
    (add-hook 'slime-mode-hook
              (lambda ()
                (unless (slime-connected-p)
                  (save-excursion (slime)))))

    ;; Ключи для SLIME
    :bind (:map slime-mode-map
                ("C-c C-c" . slime-compile-defun)
                ("C-c C-k" . slime-compile-and-load-file)
                ("C-c C-z" . slime-switch-to-output-buffer))))

;; Настройка slime-company для автодополнения
(when (my/ensure-package 'slime-company "https://github.com/anwyn/slime-company")
  (use-package slime-company
    :after slime
    :config
    (setq slime-company-completion 'fuzzy
          slime-company-after-completion 'slime-company-just-one-space)
    (slime-company-init)))

;; Настройка lispy для интерактивного редактирования
(use-package lispy
  :hook ((emacs-lisp-mode lisp-mode) . lispy-mode)
  :custom
  (lispy-colon-p nil)
  (lispy-close-quotes-at-end-p t)
  (lispy-key-theme '(special lispy c-digits))
  :bind (:map lispy-mode-map
              ("C-M-f" . lispy-forward)
              ("C-M-b" . lispy-backward)
              ("C-M-u" . lispy-up)
              ("C-M-d" . lispy-down)))

;; Функция для форматирования Lisp кода
(defun my/lisp-format-buffer ()
  "Форматирует текущий буфер с Lisp кодом."
  (interactive)
  (save-excursion
    (goto-char (point-min))
    (while (not (eobp))
      (when (looking-at "^\\s-*$")
        (delete-region (point) (line-end-position)))
      (forward-line))
    (indent-region (point-min) (point-max))))

;; Функция для вставки основных Lisp конструкций
(defun my/insert-lisp-construct ()
  "Вставляет выбранную Lisp конструкцию."
  (interactive)
  (let ((construct (completing-read "Вставить конструкцию: "
                                    '("defun" "defmacro" "defparameter" "defvar"
                                      "let" "let*" "cond" "case" "if" "when" "unless"
                                      "loop" "dotimes" "dolist" "lambda"))))
    (cond
     ((string= construct "defun")
      (insert "(defun () \n  \n  )")
      (backward-char 4))
     ((string= construct "defmacro")
      (insert "(defmacro () \n  \n  )")
      (backward-char 4))
     ((string= construct "let")
      (insert "(let () \n  \n  )")
      (backward-char 4))
     ((string= construct "lambda")
      (insert "(lambda () \n  \n  )")
      (backward-char 4)))))

(define-prefix-command 'my-lisp-map)
(global-set-key (kbd "C-c l") 'my-lisp-map)

;; Дополнительные привязки для Lisp разработки
(define-key my-lisp-map (kbd "f") 'my/lisp-format-buffer)
(define-key my-lisp-map (kbd "i") 'my/insert-lisp-construct)
(define-key my-lisp-map (kbd "p") 'paredit-mode)
(define-key my-lisp-map (kbd "r") 'rainbow-delimiters-mode)
(define-key my-lisp-map (kbd "h") 'highlight-parentheses-mode)
;; Для Slime
(define-key my-lisp-map (kbd "s") 'slime)
(define-key my-lisp-map (kbd "e") 'slime-eval-last-expression)
(define-key my-lisp-map (kbd "b") 'slime-eval-buffer)
(define-key my-lisp-map (kbd "l") 'slime-repl)

;; Сообщение о загрузке Lisp окружения
(add-hook 'emacs-startup-hook
  (lambda ()
    (message "Lisp окружение настроено: отступы 2 пробела, paredit, rainbow-delimiters")))
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; 8. Автодополнение
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
(use-package company
  :hook (prog-mode . company-mode)
  :custom
  (company-idle-delay 0.3)
  (company-minimum-prefix-length 2))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; 9. Сниппеты (шаблоны кода)
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
(use-package yasnippet
  :config
  (yas-global-mode)
  :bind (:map yas-minor-mode-map
              ("C-c y n" . yas-new-snippet)
              ("C-c y e" . yas-expand)))
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; 10. Команды для управления пакетами
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
(defun my/show-packages-status ()
  "Показывает статус всех пакетов из my/core-packages."
  (interactive)
  (message "=== Статус пакетов ===")
  (dolist (pkg-spec my/core-packages)
    (let* ((pkg-name (car pkg-spec))
           (pkg-str (symbol-name pkg-name))
           (pkg-dir (expand-file-name pkg-str my-manual-packages-dir))
           (installed-p (or (package-installed-p pkg-name)
                            (featurep pkg-name)
                            (file-exists-p pkg-dir))))
      (message "%s: %s" pkg-str
               (cond
                ((package-installed-p pkg-name) "✓ Установлен (package.el)")
                ((featurep pkg-name) "✓ Загружен (manual-packages)")
                ((file-exists-p pkg-dir) "✓ Файлы есть (manual-packages)")
                (t "✗ Отсутствует"))))))

;; Привязываем команды к клавишам
(define-prefix-command 'my-packages-map)
(global-set-key (kbd "C-c m") 'my-packages-map)
(define-key my-packages-map (kbd "s") 'my/show-packages-status)
(define-key my-packages-map (kbd "d") 'my/download-missing-packages)
(define-key my-packages-map (kbd "u") 'my/update-all-packages)
(define-key my-packages-map (kbd "c") 'my/clean-manual-packages)
(define-key my-packages-map (kbd "f") 'my/fix-problematic-packages)
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; 11. Завершение инициализации
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Восстанавливаем GC на нормальный уровень
(add-hook 'emacs-startup-hook
          (lambda ()
            (setq gc-cons-threshold (* 16 1024 1024))  ; 16MB
            (message "Emacs готов.")
            ;; Исправляем структуру проблемных пакетов
            (run-with-timer 0.5 nil 'my/fix-problematic-packages)
            ;; Показываем статус пакетов при запуске
            (run-with-timer 1.0 nil 'my/show-packages-status)))
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; 12. Дополнительные инструменты для разработки
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Проверка синтаксиса
(use-package flycheck
  :if (my/ensure-package 'flycheck "https://github.com/flycheck/flycheck")
  :hook (prog-mode . flycheck-mode)
  :custom
  (flycheck-check-syntax-automatically '(save mode-enabled))
  (flycheck-idle-change-delay 2.0))



(provide 'init)
;;; init.el ends here
