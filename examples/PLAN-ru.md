# План разработки примеров шифрования (Delphi, Pascal, Java, .NET, Python, PHP)

Дата: 24.11.2026. Редакция 9 (исполнение идёт, состояние в разделе 17). Лицензия для CI отложена.

## 1. Цель

Дать разработчику готовый код для каждого способа передачи ключа.
Каждый пример должен собираться и запускаться за 10 минут по файлу README.

Минимальный выпуск (приоритет P1): этапы 0–3. Он закрывает самые частые вопросы поддержки.

## 2. Что уже есть

| Пример | Путь | Состояние |
|---|---|---|
| Lazarus + IBX (GUI) | `examples/app/Example_ForLazarus_IBX` | Работает на Windows. В `dbcrypthelper.pas` опечатка `cdelc` (ветка не-Windows не компилируется). Ключ только 32 байта. |
| KeySource: C++, Delphi, Lazarus | `examples/keysource/<язык>` | Работает. Нет README и сборки для Linux. |
| gbak + KeyHolderStdin на Delphi и C | в исходниках HQbird (`src/plugins/crypt/db/stdin/sample`) | В репозитории руководства нет. |

Двоичных файлов в репозитории нет. Файл `README.md` в корне ссылается на архив примера в Releases 1.0.

## 3. Способы передачи ключа

Таблица показывает, какой способ подходит драйверу. Она определяет состав примеров.

| Способ | Защищённый обмен | Где работает | Состояние |
|---|---|---|---|
| A. `fbcrypt` + `fbcrypt_callback(nil)` | да | Драйверы на ISC API: FireDAC, IBX, SQLdb, ZeosLib | работает (Free Pascal SQLdb, Firebird 4.0 и 5.0) |
| B. `fbcrypt` + `fbcrypt_callback(provider)` | да | Код на объектно-ориентированном API: `Firebird.pas`, `fbintf`, Python `firebird-driver` | работает (Python, Firebird 4.0) |
| C. Клиентский `KeyHolder` + `KeySource` | да | Любой драйвер, который загружает `fbclient` | работает (Python, Java native, PHP; Firebird 4.0) |
| D. Статическое значение в параметре драйвера | нет, нужен `UnsafeClient = true` | Jaybird (`dbCryptConfig`), .NET (`crypt key`), Python `firebird-driver` (`crypt_callback`) | работает (Java, .NET, Python; Firebird 4.0) |
| E. `fbcrypt` из управляемого или скриптового кода | да | Jaybird native (JNA), PHP (FFI), Python `fdb` (`ctypes`) | работает (Jaybird native и PHP, Firebird 4.0); `fdb` не проверен; .NET embedded не работает |

Пояснения к способу E:

- Все четыре драйвера вызывают `isc_attach_database`. Библиотека `fbclient` берёт обратный вызов из переменной потока только в функциях ISC API. Поэтому `fbcrypt_callback(nil)` должен работать.
- Условия: вызов в том же потоке ОС, что и подключение; тот же экземпляр `fbclient`, путь к которому передан в `fbcrypt_init`.
- Python `firebird-driver` использует объектно-ориентированный API и создаёт `IProvider` внутри `connect`. Для него `fbcrypt_callback(nil)` не работает (проверено). Работает способ B: пример заменяет метод `iProvider.set_dbcrypt_callback` и вызывает `fbcrypt_callback(provider)`.
- .NET: в режиме `ServerType=Embedded` провайдер 10.3.4 не передаёт пароль и не подключается к удалённому серверу (`unavailable database`). Способ E для .NET исключён.
- При `UnsafeClient = false` способы B и C работают, способ D завершается ошибкой `Too long reply from callback >1Mb` (проверено).

## 4. Общие правила для всех примеров

- Один набор сценариев для всех языков (раздел 5). Одинаковые имена и одинаковый вывод.
- Существующие пути не меняются: `examples/app/Example_ForLazarus_IBX`, `examples/keysource/<язык>`. На них есть ссылки из руководства и из Releases.
- Новые примеры: `examples/<язык>/<пример>`. Библиотеки для нескольких языков: `examples/keysource/<язык>`, `examples/keychecker/<язык>`.
- Общий каталог `examples/common`: тестовая база, тестовые ключи `Red` и `Green`, скрипты `setup` и `cleanup` для Windows и Linux.
- Общий файл `examples/common/server-unsafe-client.md`: настройка сервера для способа D.
- Двоичные файлы плагина (`fbcrypt`, `fbclient`, OpenSSL) в репозиторий не добавляются. README говорит, из какого пакета их взять.
- В коде нет рабочих ключей. Ключ читается из файла или переменной окружения. Ключ не передаётся в командной строке.
- Каждый пример проверяет коды возврата `fbcrypt_*` и показывает текст ошибки.
- Каждый пример имеет файл `expected-output.txt` и скрипт `run-test`. Скрипт запускает пример и сравнивает вывод с файлом.
- README в каждом каталоге: что нужно установить, как собрать, как запустить, ожидаемый вывод, способ передачи ключа (A–E).
- README пишется на русском языке. Английский перевод делается на этапе 8.

## 5. Сценарии

| № | Сценарий | Что показывает | Версии Firebird |
|---|---|---|---|
| S1 | Подключение с ключом | `fbcrypt_init`, `fbcrypt_key`, `fbcrypt_callback`, обычный запрос | 3.0, 4.0, 5.0 |
| S2 | Ошибки ключа | нет ключа, неверное значение, неверное имя; разбор текста ошибки | 3.0, 4.0, 5.0 |
| S3 | Несколько ключей и баз | два ключа в списке, две базы; замена ключей через `fbcrypt_init(nil)` | 3.0, 4.0, 5.0 |
| S4 | Потоки и пул | `fbcrypt_callback(nil)` в каждом потоке; пул подключений | 3.0, 4.0, 5.0 |
| S5 | Шифрование и мониторинг | `ALTER DATABASE ENCRYPT/DECRYPT`, смена ключа, процент из `MON$DATABASE` | 3.0, 4.0, 5.0 |
| S6 | Резервная копия из программы | запуск `gbak`, ключ передаётся процессу | 4.0, 5.0 и отдельный вариант для 3.0 |
| S7 | KeySource | библиотека с `MakeKeys` для приложения без исходного кода | 3.0, 4.0, 5.0 |
| S8 | Хранение ключа | ключ из файла с правами доступа, из DPAPI (Windows), ввод пользователем, `Prompt` в embedded-режиме | 3.0, 4.0, 5.0 |
| S9 | Индивидуальные ключи клиентов | `ClientKeygen`, параметр `Logger`, запись в `firebird.log` | только 5.0 |
| S10 | KeyChecker | библиотека с функцией `CheckKey` | 3.0, 4.0, 5.0 |
| S11 | Резервная копия через Services API | параметры `isc_spb_bkp_keyholder`, `isc_spb_bkp_keyname`, `isc_spb_bkp_crypt` | 4.0, 5.0 |

Сценарий S6 зависит от версии:

- **Firebird 4.0 и 5.0:** `gbak -KeyHolder KeyHolderStdin`, ключ записывается в stdin процесса.
- **Firebird 3.0:** переключателя `-KeyHolder` нет. Программа создаёт временный файл ключа с правами только для текущего пользователя, запускает `gbak -KEYFILE <файл> -KEYNAME <имя>` и удаляет файл. Переключатель `-KEY` не используется: значение видно в списке процессов.

## 6. Delphi

Каталог `examples/delphi`. Минимальная версия: Delphi 10.4 Sydney. Проекты сохраняются в формате 10.4. Платформы: Win32 и Win64.

| Пример | Сценарии | Способ | Приоритет | Замечания |
|---|---|---|---|---|
| `FbCryptApi.pas` | — | A, B | P1 | Общий модуль: объявления `fbcrypt_*`, класс-обёртка, разбор hex-ключа. Позднее связывание (`LoadLibrary`). |
| `console-firedac` | S1, S2, S3 | A | P1 | Путь к `fbclient.dll` берётся из `TFDPhysFBDriverLink.VendorLib` и передаётся в `fbcrypt_init`. |
| `gbak-stdin` | S6 | — | P1 | `CreateProcess` с каналом для stdin. За основу взять `gbakrun.pas` из исходников HQbird. Backup, restore, nbackup. Вариант для 3.0. |
| `threads-firedac` | S4 | A | P2 | Рабочие потоки и пул FireDAC (`Pooled=True`). Показать ошибку без вызова в потоке и исправление. |
| `vcl-firedac` | S1, S5, S8 | A | P2 | Форма: параметры подключения, шифрование, смена ключа, полоса прогресса. Аналог примера Lazarus. |
| `console-ooapi` | S1, S3, S11 | B | P2 | `Firebird.pas`, `IProvider`, `fbcrypt_callback(provider)`. Резервная копия через `IService`. |
| `console-ibx` | S1 | A | P3 | IBX для Delphi. Короткий пример. |

## 7. Pascal (Lazarus / Free Pascal)

Каталог `examples/lazarus`. Версии: Lazarus 4.x, FPC 3.2.2. Платформы: Windows и Linux.

| Пример | Сценарии | Способ | Приоритет | Замечания |
|---|---|---|---|---|
| Исправить существующий IBX-пример | S1, S5 | A | P1 | Исправить `cdelc` на `cdecl`. Ключи 16, 24 и 32 байта. Собрать и проверить на Linux (`libfbcrypt.so`). Путь примера не менять. |
| `console-sqldb` | S1, S2, S3 | A | P1 | SQLdb (`TIBConnection`). Без сторонних пакетов. |
| `gbak-stdin` | S6 | — | P1 | `TProcess` с каналом `Input`. Windows и Linux. Вариант для 3.0. |
| `threads-sqldb` | S4 | A | P2 | `TThread`, отдельное подключение в каждом потоке. |
| `console-fbintf` | S1, S3 | B | P2 | Пакет `fbintf`, `fbcrypt_callback(provider)`. |
| `console-zeos` | S1 | A | P3 | ZeosLib. Короткий пример. По запросу пользователей. |

## 8. Java

Каталог `examples/java`. Версии: Java 17, Maven, Jaybird 5 и 6.

| Пример | Сценарии | Способ | Приоритет | Замечания |
|---|---|---|---|---|
| `server-setup` | — | D | P1 | README: `UnsafeClient = true`, `WireCrypt = Required`, аутентификация `Srp256`. Проверка, что без `WireCrypt` ключ виден в трафике. |
| `jdbc-basic` | S1, S2 | D | P1 | `dbCryptConfig` через `Properties` и через URL. Формы `base64:` и `base64url:`. В URL использовать `base64url:` или заменять `+` на `%2B`. |
| `gbak-stdin` | S6 | — | P1 | `ProcessBuilder`, запись ключа в `OutputStream` процесса. Вариант для 3.0. |
| `jdbc-datasource` | S1, S4 | D | P2 | `FBSimpleDataSource` и пул HikariCP: ключ в свойствах источника данных. |
| `spring-boot` | S1, S5, S8 | D | P2 | Ключ из переменной окружения или хранилища секретов, а не из `application.properties`. Шифрование и опрос `MON$DATABASE`. |
| `services-backup` | S11 | D | P2 | `FBBackupManager` со свойством `dbCryptConfig`. Сначала проверка на этапе 1. |
| `jdbc-native-keysource` | S1, S7 | C | P2 | Jaybird native (JNA). Java-код не меняется. |
| `jdbc-native-fbcrypt` | S1, S2, S3 | E | P1 | Собственный интерфейс JNA для `fbcrypt`. Для пула нужна обёртка `DataSource`, которая вызывает `fbcrypt_callback(null)` перед `getConnection`. Виртуальные потоки использовать нельзя. |

Каждый README начинается с требований к серверу из `server-setup`.

## 9. .NET

Каталог `examples/dotnet`. Версии: .NET 8, `FirebirdSql.Data.FirebirdClient` (актуальная версия). Платформы: Windows и Linux.

| Пример | Сценарии | Способ | Приоритет | Замечания |
|---|---|---|---|---|
| `ado-basic` | S1, S2 | D | P1 | Параметр `crypt key` (синоним `cryptkey`) в строке подключения: base64 от строки `<имя>:0x..,0x..,`. Свойство `FbConnectionStringBuilder.CryptKey` типа `byte[]`. Показать код, который строит значение. |
| `gbak-stdin` | S6 | — | P2 | `Process` с `RedirectStandardInput`. Вариант для 3.0. |
| `ado-pool` | S1, S4 | D | P2 | Пул провайдера (`Pooling=true`). Ключ входит в строку подключения, отдельных вызовов в потоках нет. |
| `efcore` | S1, S5, S8 | D | P2 | EF Core. Ключ из переменной окружения, `user-secrets` или DPAPI, а не из `appsettings.json`. |
| ~~`embedded-fbcrypt`~~ | S1 | E | — | Исключён: проверка на этапе 1 показала, что способ не работает (раздел 3). |

Требования к серверу такие же, как для Java: `UnsafeClient = true` и `WireCrypt = Required`.

## 10. Python

Каталог `examples/python`. Версии: Python 3.11 и новее, пакет `firebird-driver` (актуальная версия). Платформы: Windows и Linux.

| Пример | Сценарии | Способ | Приоритет | Замечания |
|---|---|---|---|---|
| `driver-fbcrypt` | S1, S2, S3 | B | P1 | `fbcrypt` через `ctypes`, вызов `fbcrypt_callback(provider)`. Защищённый обмен. Основной способ. |
| `driver-keysource` | S1, S7 | C | P1 | Клиентский `firebird.conf` с `KeyHolderPlugin = KeyHolder` и библиотека `KeySource`. Для приложений без изменения кода. |
| `driver-callback` | S1, S2 | D | P2 | Параметр `crypt_callback` функции `connect`. В `firebird-driver` 2.0.3 класс `iCryptKeyCallbackImpl` содержит ошибку, пример устанавливает свою функцию обратного вызова. |
| `gbak-stdin` | S6 | — | P2 | `subprocess.run(..., input=...)`. Вариант для 3.0. |

Другие драйверы (только абзац в README, без примеров):

- `fdb` (устарел): параметра для ключа нет. Драйвер использует ISC API, поэтому возможен способ E через `ctypes`.
- `firebirdsql` (чистый Python): в `wireprotocol.py` операция `op_crypt_key_callback` только объявлена. Считаем, что ключ не поддержан; подтвердить на этапе 1.

## 11. PHP

Каталог `examples/php`. Версии: PHP 8.2 и новее, расширения `pdo_firebird` и `php-firebird` (`ibase_*`). Платформы: Windows и Linux.

Оба расширения вызывают `isc_attach_database`. Параметра подключения для ключа в них нет (проверено по исходникам).

| Пример | Сценарии | Способ | Приоритет | Замечания |
|---|---|---|---|---|
| `pdo-keysource` | S1, S7 | C | P1 | `KeyHolderPlugin = KeyHolder` и библиотека `KeySource` на веб-сервере. Основной способ. Тот же способ для `ibase_connect` описать в README. |
| `pdo-ffi-fbcrypt` | S1, S2, S3 | E | P2 | Расширение FFI загружает `fbcrypt`. Вызовы `fbcrypt_init`, `fbcrypt_key`, `fbcrypt_callback(NULL)` перед `new PDO`. Проверить постоянные подключения и сборки ZTS. |
| `gbak-stdin` | S6 | — | P3 | `proc_open` с каналом для stdin. |

README должен описать, где хранить ключ на веб-сервере и какие права доступа нужны для `php-fpm` и Apache.

## 12. ClientKeygen и KeyChecker

Обе возможности публикуются в руководстве и получают примеры (решение 3).

| Задача | Сценарии | Приоритет | Замечания |
|---|---|---|---|
| Расширить раздел «Индивидуальные ключи клиентов» в `doc/ru/_fbcrypt-keygen.adoc` | S9 | P2 | Полный порядок действий: создание ключей, выдача клиентам, включение `Logger`, пример строки в `firebird.log`, замена ключа клиента. |
| Расширить раздел `KeyChecker` в `doc/ru/_fbcrypt-config.adoc` | S10 | P2 | См. факты ниже. |
| `examples/clientkeygen` | S9 | P2 | Скрипты для Windows и Linux: создать 3 клиентских ключа, подключиться с каждым, показать записи журнала. |
| `examples/keychecker/<язык>` | S10 | P3 | Библиотека на C++, Delphi и Lazarus. Пример: запись имени ключа и имени программы в журнал. Сборка для Windows и Linux. |

Состояние: все четыре задачи выполнены 24.11.2026. Библиотека `KeyChecker` для Delphi не написана (нет компилятора).

Факты о `CheckKey` (исходники и проверка на Firebird 5.0):

- Функция ничего не возвращает. Отклонить ключ она не может.
- Она получает указатель на значение ключа, доступный для записи. Она может изменить значение на месте. Длину изменить нельзя.
- Плагин вызывает её для ключей из `KeyHolder.conf` и `KeySource`, для статического значения от клиента (`UnsafeClient = true`) и в `KeyHolderStdin`.
- Для ключа, полученного защищённым обменом (`fbcrypt`), сервер её не вызывает.

Факты о клиентских ключах (проверка на Firebird 5.0):

- Клиентский ключ: 64 байта, зашифрован значением `License`. Ключ базы данных должен иметь длину 32 байта.
- Запись `DbCrypt login from <адрес> using key <номер>` создаётся до проверки ключа.
- Обычный ключ базы данных продолжает работать. Списка отозванных ключей нет.

Перед публикацией проверить, что утилита `ClientKeygen` входит в пакет плагина для Firebird 5.0.

## 13. Этапы

| Этап | Содержание | Приоритет | Оценка |
|---|---|---|---|
| 0 | `examples/common`, формат `run-test`, исправление IBX-примера, README для существующих примеров | P1 | 3 дня |
| 1 | Практические проверки способа E и сценария S11 (раздел 16, вопрос 2). Результат: строка «работает / не работает» в разделе 3 | P1 | 3 дня |
| 2 | S1–S3: Delphi `console-firedac`, Lazarus `console-sqldb`, Java `jdbc-basic` и `server-setup`, .NET `ado-basic` | P1 | 5 дней |
| 3 | S6 для Delphi, Lazarus, Java (с вариантом для 3.0); `keysource` для Linux; Python `driver-keysource`, PHP `pdo-keysource` | P1 | 4 дня |
| 4 | S4 (потоки и пул): Delphi, Lazarus, Java, .NET | P2 | 3 дня |
| 5 | Delphi `vcl-firedac`, Java `spring-boot`, .NET `efcore`, Python `driver-callback`; S6 для .NET и Python | P2 | 5 дней |
| 6 | Объектно-ориентированный API (Delphi, `fbintf`), S11, `jdbc-native-keysource` | P2 | 4 дня |
| 7 | `ClientKeygen` и `KeyChecker`: разделы руководства, примеры S9 и S10 | P2 | 3 дня |
| 8 | Глава «Примеры» в руководстве, обновление `README.md`, английские README | P2 | 3 дня |
| 9 | Примеры P3, которые подтвердил этап 1 | P3 | 4 дня |
| 10 | Сборка в CI, архивы в Releases | P2 | 2 дня |

Оценки грубые: один разработчик, без ожидания ответов. Всего 39 дней, из них P1 — 15 дней.

Этап 1 идёт до написания кода: его результат меняет состав примеров.
Этап 10 зависит от тестовой лицензии. До её появления CI только собирает примеры, а скрипты `run-test` запускаются вручную.

## 14. Проверка

Полная матрица (сценарии S1, S2 и S6): Firebird 3.0, 4.0, 5.0 и HQbird 5; Windows x64 и Linux x64.

Сокращённая матрица (остальные сценарии): Firebird 5.0, Windows x64 и Linux x64. Win32 проверяется только для Delphi `console-firedac`.

Критерии готовности примера:

1. Собирается по README на чистой машине.
2. Скрипт `run-test` проходит на своей матрице.
3. Без ключа подключение завершается ожидаемой ошибкой.
4. В коде и в истории git нет рабочих ключей.
5. README называет способ передачи ключа (A–E) и требования к серверу.
6. На пример есть ссылка из руководства (`doc/ru`).

## 15. Риски

| Риск | Что делать |
|---|---|
| Клиентская библиотека `fbcrypt` и серверные плагины из разных пакетов не работают вместе | README называет пакет и версию. Скрипт `setup` проверяет наличие файлов. |
| Разная разрядность приложения и `fbclient` / `fbcrypt` | Отдельная строка в README и понятный текст ошибки при `fbcrypt_init = -1`. |
| Срок пробной лицензии заканчивается | Решить вопрос тестовой лицензии до этапа 10. |
| Способ D читают как безопасный | Каждый README для способа D начинается с предупреждения и требований `WireCrypt = Required`. |
| Способ E не работает в каком-то драйвере | Пример заменяется абзацем в README со способом C. |
| OpenSSL на Linux: плагины 3.0 и 4.0 требуют `libcrypto.so.1.1` | Скрипт `setup` проверяет библиотеку и показывает имя пакета. |

## 16. Решения и открытые вопросы

Решения от 23.11.2026:

1. **Jaybird native.** Свойство `dbCryptConfig` в режимах native и embedded не работает (руководство Jaybird 6, раздел 9.4). Используются способы C и E.
2. **Лицензия для CI.** Отложено. Постоянную тестовую лицензию добавим позже.
3. **`ClientKeygen` и `KeyChecker`.** Публикуем (раздел 12).
4. **Минимальная версия Delphi.** Delphi 10.4.
5. **.NET, Python, PHP.** Примеры нужны (разделы 9–11).

Открытые вопросы:

1. Тестовая лицензия для CI.
2. Практические проверки этапа 1: способ E для Jaybird native, .NET embedded, PHP FFI; сценарий S11 через `fbcrypt` и через Jaybird `FBBackupManager`; драйвер `firebirdsql`.
3. Предложение разработчикам плагина: добавить в `fbcrypt` функцию, которая возвращает указатель на `ICryptKeyCallback`. Тогда Python `firebird-driver` (`crypt_callback`) и другие драйверы на объектно-ориентированном API получат защищённый обмен ключом без способа D.
4. Нужны ли английские README раньше этапа 8.
5. Тестовые лицензии: для 3.0 и 4.0 до 07.12.2026, для 5.0 до 01.02.2027. Для CI нужна постоянная.
6. Delphi: компилятора нет. JDK 17, Maven, PHP 8.4 и Lazarus 4.8 установлены на машине разработки.
7. .NET: способа с защищённым обменом ключом нет. Возможное решение — поддержка обратного вызова в провайдере или функция из вопроса 3.

## 17. Состояние работ

Проверено 24.11.2026 на Windows x64: локальная сборка HQbird 4.0 (порт 3070) и HQbird 5.0.5 (порт 3071).
Скрипт `run-all-tests.ps1`: 23 теста на 5.0 и 22 теста на 4.0 проходят (пример `clientkeygen` только для 5.0).

| Работа | Состояние |
|---|---|
| `examples/common`: `setup.ps1`, `start-server.ps1`, `stop-server.ps1`, `cleanup.ps1`, `new-keysource-client.ps1`, `run-test.ps1`, `run-all-tests.ps1`, тестовые ключи, README | готово, проверено |
| Python: `driver-fbcrypt`, `driver-keysource`, `driver-callback`, `gbak-stdin`, `encrypt-monitor` (S5), `services-backup` (S11) | готово, тесты проходят |
| .NET: `ado-basic`, `gbak-stdin`, `ado-pool` (S4), `efcore` (S8) | готово, тесты проходят |
| Java: `jdbc-basic`, `jdbc-native-fbcrypt`, `jdbc-native-keysource`, `gbak-stdin`, `jdbc-datasource` (S4), `spring-boot` (S8) | готово, тесты проходят |
| PHP: `pdo-ffi-fbcrypt`, `pdo-keysource`, `gbak-stdin` | готово, тесты проходят |
| Free Pascal: `console-sqldb`, `gbak-stdin`, `threads-sqldb` (S4), модули `fbcryptapi.pas`, `examplecommon.pas` | готово, тесты проходят |
| Lazarus IBX: опечатка `cdelc` и имя `libfbcrypt.so` | исправлено; проект собран (Lazarus 4.8, IBX), подключение с ключом `Red` проверено на Firebird 5.0; архив в релизе 1.1. Шифрование из программы, ключи 16 и 24 байта, Linux не проверены |
| Этап 1: способы B, C, D, E (Java, PHP), .NET embedded | проверено (раздел 3) |
| Этап 1: S11 через Services API | проверено: нужны обратный вызов ключа и параметры `keyholder`, `keyname` |
| Этап 1: `fdb`, `firebirdsql`, ZTS и постоянные подключения PHP | не сделано |
| Delphi | `console-firedac` и модули `common` написаны 03.12.2026, не собраны: нет компилятора Delphi; модули `common` проверены FPC в режиме Delphi. Остальные примеры не начаты |
| S9 `clientkeygen` и S10 `keychecker` (C++, Free Pascal), разделы руководства о клиентских ключах и `KeyChecker` | готово, проверено на Firebird 5.0 |
| Java `services-backup`, Lazarus `console-fbintf` и `console-zeos`, GUI-примеры | не начато |

Что не проверено:

- **Firebird 3.0.** Вариант `gbak -KEYFILE` написан по исходным кодам. Локальная сборка 3.0 не содержит `firebird.exe`.
- **Linux.** Скриптов `setup.sh` нет.
- **Способы при `UnsafeClient = false`** проверены только на Firebird 4.0.

Найдено при проверке:

- `firebird-driver` 2.0.3: встроенная функция обратного вызова `iCryptKeyCallbackImpl` завершается с `TypeError`, процесс аварийно завершается. Стоит сообщить авторам драйвера.
- Клиент без строки `Providers = Remote` пробует другие серверы Firebird этого компьютера. Тогда сообщение об ошибке приходит от чужого сервера. Каталог `client` примеров содержит эту строку.
- Windows PowerShell 5.1: `isql` не выполняет команды, записанные в `StandardInput` процесса. Скрипт `setup.ps1` использует файл сценария и переключатель `-i`.
- PHP и Jaybird native загружают `fbclient` по имени. Каталог клиента плагина должен быть первым в пути поиска (`PATH`, `jna.library.path`).
- Обратный вызов `fbcrypt_callback(nil)` действует только для потока, который его вызвал. Поток без вызова получает `Key not set` (проверено в Java и Free Pascal).
- Пул провайдера .NET не ждёт свободное подключение: `Connection pool is full`.
- При `UnsafeClient = false` способы B, C и E работают во всех проверенных языках. Способ D завершается ошибкой `Too long reply from callback >1Mb`.

## 18. История изменений

- Редакция 1: первый план (Delphi, Lazarus, Java).
- Редакция 2: решения по вопросам, добавлены .NET, Python, PHP, `ClientKeygen`, `KeyChecker`.
- Редакция 3 (ревью): таблица способов A–E; вариант S6 для Firebird 3.0; сценарий S11; приоритеты; проверки перенесены на этап 1; сохранены существующие пути; `run-test`; сокращённая матрица; риски; факты о `CheckKey` и драйверах проверены по исходникам.
- Редакция 4: начато исполнение. Готовы `examples/common`, примеры Python и .NET. Добавлен пример `driver-fbcrypt` (способ B для Python). Пример .NET `embedded-fbcrypt` исключён. Состояние в разделе 17.
- Редакция 5: готовы примеры Java (4) и PHP (3). Способ E подтверждён для Jaybird native и PHP. Примеры Free Pascal написаны, но не собраны.
- Редакция 6: примеры Free Pascal собраны и проверены. Все 15 тестов проходят на Firebird 4.0 и 5.0.
- Редакция 7: сценарии S4 (пул и потоки), S5 (шифрование и мониторинг), S8 (ключ из окружения), S11 (Services API). Всего 22 теста.
- Редакция 8: примеры `clientkeygen` (S9) и `keychecker` (S10). Расширены разделы руководства «Индивидуальные ключи клиентов» и «Библиотека KeyChecker».
- Редакция 9: пример Lazarus IBX собран с IBX4Lazarus. Архив `AppLazarus-IBX-x86_64-win64.zip` добавлен в релиз 1.1.
