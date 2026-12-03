# Примеры для Delphi

Компоненты: FireDAC (`TFDConnection`, драйвер `FB`). FireDAC работает через `fbclient.dll` (ISC API).
Ключ передаёт библиотека `fbcrypt` с защищённым обменом (способ A). Параметр `UnsafeClient = true` на сервере не нужен.

## Что нужно

- Delphi 10.4 Sydney или новее. Платформы Win32 и Win64.
- Драйвер FireDAC для сервера Firebird (`FireDAC.Phys.FB`). Проверьте, что он есть в вашей редакции Delphi.
- Клиентские файлы плагина: `Client\32bit` для программы Win32, `Client\64bit` для программы Win64.
- Тестовый сервер: см. [../common/README.md](../common/README.md). Перед запуском загрузите `test-env.ps1`.

Разрядность программы должна совпадать с разрядностью `fbclient.dll` и `fbcrypt.dll`.
Для программы Win32 тестовый каталог `client` должен содержать 32-битные файлы.

## Примеры

| Каталог | Что показывает |
|---|---|
| [console-firedac](console-firedac) | Подключение с ключом через FireDAC. Один ключ, два ключа, замена ключей, ошибки (сценарии S1, S2, S3). |

Сборка и запуск в окне RAD Studio Command Prompt:

```powershell
cd console-firedac
```

```powershell
dcc32 -B -Q -NUlib ConsoleFireDAC.dpr
```

```powershell
.\ConsoleFireDAC.exe
```

Перед сборкой создайте каталог `lib`. Для Win64 используйте `dcc64`.
Проверка: `.\run-test.ps1` в каталоге примера. Если `dcc32` нет в `PATH`, скрипт пропускает пример.

В IDE откройте файл `ConsoleFireDAC.dpr`. Delphi создаст файл проекта `.dproj`.

## Общие модули

| Файл | Назначение |
|---|---|
| `common/FbCryptApi.pas` | Класс `TFbCrypt`: загрузка `fbcrypt.dll`, список ключей, регистрация обратного вызова. |
| `common/ExampleCommon.pas` | Переменные окружения, чтение файла ключей, запись ключа `0x..,0x..,`. |

`FbCryptApi.pas` загружает `fbcrypt.dll` динамически (`LoadLibrary`). Функции `fbcrypt_*` используют соглашение `stdcall`.

## Правила работы с fbcrypt в FireDAC

1. FireDAC и `fbcrypt` должны использовать один `fbclient.dll`. Задайте `TFDPhysFBDriverLink.VendorLib` до первого подключения и передайте тот же каталог в `TFbCrypt.Create`.
2. Вызывайте `TFbCrypt.RegisterForThread` в том потоке, который открывает подключение, перед `Connection.Open`. Для каждого рабочего потока — отдельный вызов.
3. Если в модуле данных (`.dfm`) у `TFDConnection` задано `Connected = True`, подключение откроется при создании формы, до вызова `fbcrypt`. Установите `Connected = False` и открывайте подключение в коде.
4. Список ключей общий для процесса. `ClearKeys` удаляет все ключи.
5. Не храните рабочий ключ в коде. Пример читает ключ из файла `FBCRYPT_KEYS`. В рабочей системе используйте файл с ограниченными правами, DPAPI или сервер ключей.

## Как перенести в своё приложение

1. Скопируйте `common\FbCryptApi.pas` в проект.
2. Скопируйте файлы из `Client\32bit` (или `Client\64bit`) в каталог программы.
3. При запуске программы, до первого подключения:

```pascal
FDPhysFBDriverLink1.VendorLib := FbClientLibrary(ExtractFilePath(ParamStr(0)));
FbCrypt := TFbCrypt.Create(ExtractFilePath(ParamStr(0)));
FbCrypt.AddKey('MyKey', LoadMyKey);  // LoadMyKey: ваш способ получить ключ
```

4. Перед каждым `Open` в потоке: `FbCrypt.RegisterForThread;`

Программы без исходного кода и утилиты используют библиотеку `KeySource` (способ C): [../keysource](../keysource).

## Что не сделано

- Пример не собран и не запущен: на машине разработки примеров нет Delphi. Модули `common` проверены компилятором Free Pascal в режиме Delphi (только синтаксис).
- Примеры `gbak-stdin`, `threads-firedac`, `vcl-firedac`, `console-ooapi`, `console-ibx` из плана.
