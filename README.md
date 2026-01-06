# emacs_config_windows
README.md - Руководство по конфигурации Emacs для Lisp/SKILL разработки
Обзор конфигурации

Эта конфигурация Emacs предназначена для разработки на языках Lisp, SKILL (Cadence) и Tcl, с акцентом на Windows-совместимость. Она предоставляет полноценную IDE-среду с:

    Автоматической установкой пакетов из GitHub

    SLIME для Common Lisp разработки

    Поддержкой SKILL (.il, .ils файлы Cadence)

    Навигацией через Helm

    Автодополнением через Company

    Сниппетами через Yasnippet

    Структурным редактированием через Paredit

Структура файлов
text

~/.emacs.d/
├── init.el              # Основной конфигурационный файл
├── early-init.el        # Ранняя инициализация (оптимизация)
├── custom-vars.el       # Пользовательские переменные и лица
└── manual-packages/     # Пакеты, установленные вручную/автоматически

Быстрый старт
1. Настройка Windows
powershell

# Установить SBCL для Common Lisp
choco install sbcl

# Установить Git для автоматической загрузки пакетов
choco install git

2. Установка конфигурации
powershell

# Скопировать файлы в ~/.emacs.d/
Copy-Item init.el ~/.emacs.d/
Copy-Item early-init.el ~/.emacs.d/
Copy-Item custom-vars.el ~/.emacs.d/

3. Первый запуск

При первом запуске Emacs автоматически:

    Загрузит все пакеты из GitHub

    Создаст директорию manual-packages

    Настроит все режимы

Основные функции
Lisp/SKILL разработка
Команда	Описание
C-c l s	Запустить SLIME
C-c l e	Вычислить последнее выражение
C-c l b	Вычислить весь буфер
C-c l l	Открыть REPL
C-c l f	Форматировать Lisp код
C-c l i	Вставить Lisp конструкцию
Навигация и поиск
Команда	Описание
M-x	Поиск команд (через Helm)
C-x C-f	Поиск файлов
C-x b	Переключение буферов
C-c m	Управление пакетами
C-/	Переключение раскладки (в Helm)
Управление пакетами
Команда	Описание
C-c m s	Показать статус пакетов
C-c m d	Загрузить отсутствующие пакеты
C-c m u	Обновить все пакеты
C-c m c	Очистить manual-packages
C-c m f	Исправить проблемные пакеты
Поддерживаемые форматы файлов
Lisp/SKILL (.il, .ils, .cdf, .bdf, .lef, .def)

    Автоматический режим Lisp

    Отступы 2 пробела

    Подсветка парных скобок

    Paredit для структурного редактирования

Tcl (.tcl, .xdc, .cpf, .sdc)

    Встроенный tcl-mode

    Отступы 2 пробела

    Подсветка синтаксиса

Common Lisp (.lisp, .cl, .asd, .fasl)

    SLIME интеграция

    Автодополнение через slime-company

    Отладка и интерактивная разработка

Настройка для конкретных проектов
Cadence SKILL проекты
lisp

;; В .dir-locals.el проекта:
((lisp-mode
  . ((eval . (setq inferior-lisp-program "skill"))
     (eval . (setq slime-net-coding-system 'utf-8-unix)))))

SBCL проекты
lisp

;; В .dir-locals.el:
((lisp-mode
  . ((eval . (setq inferior-lisp-program "sbcl"))
     (eval . (setq slime-lisp-implementations
                   '((sbcl ("sbcl") :coding-system utf-8-unix)))))))

Решение проблем
1. Пакеты не загружаются
powershell

# Проверить доступность Git
git --version

# Проверить соединение с GitHub
ping github.com

2. SLIME не запускается
powershell

# Убедиться, что SBCL установлен
sbcl --version

# Проверить путь к SBCL в Emacs
M-x customize-variable RET inferior-lisp-program RET

3. Проблемы с кодировкой

Добавить в custom-vars.el:
elisp

(custom-set-variables
 '(default-process-coding-system (quote (utf-8 . utf-8)))
 '(slime-net-coding-system (quote utf-8-unix)))

Расширение конфигурации
Добавление нового пакета
lisp

;; В init.el, в список my/core-packages:
(setq my/core-packages
      '((новый-пакет "https://github.com/автор/репозиторий")
        ...))

Пользовательские функции
lisp

;; В custom-vars.el:
(custom-set-variables
 '(my/custom-setting t))

;; Или создать файл user-config.el

Производительность
Оптимизация для Windows

    Отключены лишние GUI элементы

    Установлены оптимальные GC параметры

    Кэширование путей файлов

    Отложенная загрузка пакетов

Управление памятью
lisp

;; Проверить использование памяти
M-x memory-usage

;; Принудительный сбор мусора
M-x gcmh-mode

Поддержка
Логирование ошибок
elisp

;; Включить подробное логирование
(setq debug-on-error t)

;; Просмотр логов
M-x view-echo-area-messages

Отладка проблемных пакетов
powershell

# Запустить Emacs с чистой конфигурацией
emacs -q -l init.el

Лицензия и авторские права

Конфигурация распространяется под MIT лицензией.

Автор: harkut (yanovets.vasya@gmail.com)

Версия: 2.0 (2024)
MANUAL.md - Полное руководство по конфигурации Emacs
Содержание

    Архитектура системы

    Система пакетов

    Настройки Lisp/SKILL

    Работа с Helm

    Автодополнение

    Структурное редактирование

    Отладка и профилирование

    Расширенная настройка

1. Архитектура системы
1.1 Инициализационный процесс
text

early-init.el → init.el → package.el → manual-packages → custom-vars.el

early-init.el

Файл ранней инициализации (Emacs 27+):

    Устанавливает кодировки UTF-8

    Оптимизирует сборку мусора

    Отключает GUI элементы

    Настраивает производительность для Windows

init.el

Основной конфигурационный файл:

    Секция 0: Безопасность и производительность

    Секция 0.1: Система ручной установки пакетов

    Секция 1: Система пакетов (package.el)

    Секция 2: Helm (интерфейс и навигация)

    Секция 3: Ядро Emacs и интерфейс

    Секция 4: Кодировки

    Секция 5: Ассоциации файлов

    Секция 6: Tcl Development

    Секция 7: Lisp Development

    Секция 8: Автодополнение

    Секция 9: Сниппеты

    Секция 10: Команды управления

    Секция 11: Завершение инициализации

    Секция 12: Дополнительные инструменты

1.2 Директории
text

~/.emacs.d/
├── auto-save-list/     # Автосохранения
├── manual-packages/    # Пакеты из GitHub
│   ├── helm/          # Навигация
│   ├── slime/         # Lisp IDE
│   ├── company/       # Автодополнение
│   └── ...            # Другие пакеты
├── backups/           # Резервные копии
└── snippets/         # Пользовательские сниппеты

2. Система пакетов
2.1 Автоматическая загрузка

Система автоматически загружает пакеты из трех источников:

    ELPA репозитории (GNU, NonGNU)

    GitHub через my/ensure-package

    Ручная установка в manual-packages

Функция my/ensure-package
lisp

(my/ensure-package 'имя-пакета "https://github.com/..." "файл.el")

Порядок загрузки:

    Пытается установить через package.el

    Если недоступен, клонирует из GitHub

    Если git недоступен, скачивает напрямую

    Добавляет в load-path и загружает

2.2 Список основных пакетов
lisp

(setq my/core-packages
      '((use-package "https://github.com/jwiegley/use-package")
        (helm "https://github.com/emacs-helm/helm")
        (slime "https://github.com/slime/slime")
        (company "https://github.com/company-mode/company-mode")
        ...))

2.3 Команды управления пакетами
C-c m s - Статус пакетов

Показывает статус всех пакетов из my/core-packages:
text

use-package: ✓ Установлен (package.el)
helm: ✓ Загружен (manual-packages)
slime: ✓ Файлы есть (manual-packages)
новый-пакет: ✗ Отсутствует

C-c m d - Загрузка отсутствующих пакетов

Автоматически загружает все отсутствующие пакеты из GitHub.
C-c m u - Обновление всех пакетов

Обновляет все пакеты в manual-packages через git pull.
C-c m c - Очистка manual-packages

Удаляет все пакеты из manual-packages с подтверждением.
C-c m f - Исправление проблемных пакетов

Исправляет структуру пакетов, которые неправильно распаковались.
2.4 Расширение списка пакетов
lisp

;; Добавить новые пакеты
(setq my/core-packages
      (append my/core-packages
              '((новый-пакет "https://github.com/автор/репозиторий")
                (другой-пакет "https://github.com/другой/репозиторий"))))

3. Настройки Lisp/SKILL
3.1 Режимы для файлов Cadence
Расширение	Тип файла	Режим Emacs
.il	SKILL инициализация	lisp-mode
.ils	SKILL скрипты	lisp-mode
.cdf	Cell Design Format	lisp-mode
.bdf	Behavioral Description	lisp-mode
.lef	Library Exchange Format	lisp-mode
.def	Design Exchange Format	lisp-mode
.ilinit	SKILL инициализация	lisp-mode
3.2 Настройки отступов
lisp

(setq lisp-indent-offset 2
      lisp-body-indent 2
      tab-width 2
      indent-tabs-mode nil)

3.3 SLIME настройки
Конфигурация сервера Lisp
lisp

(setq inferior-lisp-program "sbcl"  ; или "clisp", "ccl"
      slime-contribs '(slime-fancy slime-company))

Интеграция с разными Lisp реализациями
lisp

;; В .dir-locals.el проекта:
((lisp-mode
  . ((eval . (cond
              ((file-exists-p "sbcl")
               (setq inferior-lisp-program "sbcl"))
              ((file-exists-p "ccl")
               (setq inferior-lisp-program "ccl"))
              (t
               (setq inferior-lisp-program "clisp")))))))

3.4 Структурное редактирование
Paredit команды
Команда	Описание
C-M-f	Вперед через S-выражение
C-M-b	Назад через S-выражение
C-M-u	Вверх на уровень
C-M-d	Вниз на уровень
C-)	Переместить за скобку
C-}	Поднять S-выражение
Rainbow-delimiters

Цвета скобок (от внутренних к внешним):

    #FF6B6B (красный)

    #4ECDC4 (бирюзовый)

    #45B7D1 (синий)

    #96CEB4 (зеленый)

3.5 Полезные функции Lisp
my/lisp-format-buffer

Форматирует весь буфер:

    Удаляет пустые строки

    Выравнивает отступы

    Стандартизирует пробелы

my/insert-lisp-construct

Вставляет шаблоны конструкций:

    defun - определение функции

    defmacro - определение макроса

    let/let* - локальные переменные

    lambda - анонимная функция

4. Работа с Helm
4.1 Основные команды
Команда	Описание
M-x	Поиск команд Emacs
C-x C-f	Поиск файлов
C-x b	Переключение буферов
C-x r b	Управление закладками
<tab>	Выполнить действие
C-z	Показать доступные действия
4.2 Настройки для Windows
lisp

(setq helm-ff-transformer-show-only-basename nil
      helm-ff-file-name-history-use-recentf t
      helm-ff-skip-boring-files t)

4.3 Переключение раскладки

В режиме Helm:

    C-/ - переключить русскую/английскую раскладку

    Автоматически устанавливается russian-computer

5. Автодополнение
5.1 Company (общее автодополнение)
lisp

(setq company-idle-delay 0.3
      company-minimum-prefix-length 2
      company-show-quick-access t)

5.2 Slime-company (Lisp автодополнение)
lisp

(setq slime-company-completion 'fuzzy
      slime-company-after-completion 'slime-company-just-one-space)

5.3 Источники автодополнения

    Символы буфера - текущий файл

    Символы проекта - через projectile

    Системные символы - Lisp окружение

    Сниппеты - через yasnippet

6. Структурное редактирование
6.1 Lispy команды
Команда	Описание
C-M-f	Вперед (lispy-forward)
C-M-b	Назад (lispy-backward)
C-M-u	Вверх (lispy-up)
C-M-d	Вниз (lispy-down)
C-]	Завершить S-выражение
C-k	Удалить вперед
6.2 Paredit и Lispy совместно
lisp

;; Lispy для навигации, Paredit для редактирования
(setq lispy-key-theme '(special lispy c-digits)
      paredit-space-for-delimiter-predicates nil)

7. Отладка и профилирование
7.1 Включение отладки
elisp

;; Временное включение
M-x toggle-debug-on-error

;; Постоянное включение (в init.el)
(setq debug-on-error t)

7.2 Профилирование загрузки
elisp

;; Измерить время загрузки
M-x emacs-init-time

;; Профилировать use-package
(setq use-package-verbose t
      use-package-minimum-reported-time 0.1)

7.3 Отладка проблемных пакетов
elisp

;; Загрузить пакет с отладкой
(debug-on-entry 'my/ensure-package)

;; Проверить загрузку файла
M-x check-parens
M-x elisp-mode-version

8. Расширенная настройка
8.1 Пользовательские темы
elisp

;; В custom-vars.el
(custom-set-faces
 '(default ((t (:background "#202022" :foreground "white"))))
 '(hl-line ((t (:background "#2a2a2e"))))
 '(mode-line ((t (:background "#2a2a2e" :foreground "#cccccc")))))

8.2 Проект-специфичные настройки
elisp

;; .dir-locals.el в корне проекта
((nil . ((indent-tabs-mode . nil)
         (tab-width . 2)))
 (lisp-mode . ((eval . (setq inferior-lisp-program "проект-специфичный-lisp"))
               (flycheck-checker . lisp))))

8.3 Интеграция с внешними инструментами
elisp

;; Интеграция с Git
(use-package magit
  :bind ("C-x g" . magit-status))

;; Интеграция с проектами
(use-package projectile
  :config (projectile-mode))

8.4 Оптимизация производительности
elisp

;; Управление памятью
(use-package gcmh
  :config (gcmh-mode 1))

;; Ленивая загрузка
(use-package helm
  :defer 2  ; Загрузить через 2 секунды
  :demand t)

Приложение A: Клавиатурные сокращения
Глобальные команды
text

C-c l   - Lisp команды
C-c m   - Управление пакетами
C-c y   - Сниппеты
C-h C-k - Which-key справка

Helm команды
text

M-x     - Команды Emacs
C-x C-f - Поиск файлов
C-x b   - Переключение буферов
C-/     - Переключение раскладки

Lisp команды
text

C-c l s - SLIME
C-c l e - Вычислить выражение
C-c l b - Вычислить буфер
C-c l l - SLIME REPL
C-c l f - Форматировать
C-c l i - Вставить конструкцию

Приложение B: Часто задаваемые вопросы
Q: Пакеты не загружаются автоматически

A: Убедитесь, что:

    Git установлен и доступен в PATH

    Есть интернет-соединение с GitHub

    Директория manual-packages существует и доступна для записи

Q: SLIME не подключается к SBCL

A: Проверьте:

    Установлен ли SBCL: sbcl --version

    Правильный путь в inferior-lisp-program

    Нет ли конфликтов версий

Q: Проблемы с русской раскладкой в Helm

A: Настройки для Windows:
elisp

(setq helm-ff-input-method 'russian-computer
      helm-ff-input-method-verbose-flag nil)

Q: Медленная загрузка Emacs

A: Оптимизации:

    Отключите неиспользуемые пакеты

    Используйте :defer в use-package

    Увеличьте gc-cons-threshold в early-init.el

Приложение C: Полезные ресурсы
Документация

    Emacs Manual

    SLIME Manual

    SKILL Language User Guide

Сообщество

    Emacs Reddit

    Emacs Wiki

    Common Lisp Discord

Лицензия

Эта конфигурация распространяется под MIT лицензией. Вы можете:

    Использовать для любых целей

    Модифицировать и распространять

    Использовать в коммерческих проектах

Благодарности

    John Wiegley за use-package

    Thierry Volpiatto за helm

    Eric Ludlam за CEDET

    Сообщество Emacs за бесценные пакеты и документацию

Контакты

Автор: harkut (yanovets.vasya@gmail.com)

Версия конфигурации: 2.0
Дата последнего обновления: 2024
Поддерживаемые версии Emacs: 27.1+