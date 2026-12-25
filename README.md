# Beeper

Пищит спикером материнской платы, когда DeepSeek Harness (DSH) просит тебя ответить: подтверждение инструмента или вопрос агента — в любом сеансе профиля.

**English:** [README_EN.md](https://github.com/crazy-alert/dsh-beeper/blob/main/README_EN.md)

## Как это работает

Плагин слушает `approval/request` и `user-questions/request` и запускает короткий сигнал через `pcspk.py`. Сигнал не задерживает и не меняет запрос. Повторные запросы чаще 0,7 с не озвучиваются.

## Требования

- Windows x64 и штатный PC speaker, подключённый к `SPEAK±` (`F_PANEL`).
- Драйвер [InpOutx64](https://www.highrez.co.uk/downloads/inpout32/).
- Python 3 в `PATH` (или путь к `python.exe` в настройке `python`).

## Установка

1. Открой **Plugins → Discover → Add index source** и добавь индекс:
   `https://crazy-alert.github.io/dsh-beeper/market/index.json`
2. Установи и включи **Beeper**.
3. Установи драйвер (PowerShell от администратора):

   ```powershell
   git clone https://github.com/crazy-alert/dsh-beeper
   cd dsh-beeper
   powershell -ExecutionPolicy Bypass -File tools\install-driver.ps1
   ```

   Если InpOutx64 уже установлен, шаг можно пропустить. Удаление — `tools\uninstall-driver.ps1`.
4. Проверка из папки плагина: `python pcspk.py test`.

## Настройки

Строка `beeper` в `cordis.patch.yml` профиля:

| Поле | По умолчанию | Что делает |
|---|---|---|
| `python` | `python` | Путь к `python.exe`. |
| `debounceMs` | `700` | Минимум миллисекунд между сигналами. |
| `approvals` | `true` | Сигнал на запрос подтверждения. |
| `questions` | `true` | Сигнал на вопрос пользователю. |

## Ограничения

- Только Windows и только реальный PC speaker, не колонки.
- InpOutx64 — сторонний драйвер с универсальным доступом к портам ввода-вывода. Это ослабляет изоляцию ядра; ставь его осознанно. На системах с Secure Boot драйвер может не загрузиться.
- Скрипт установки драйвера добавляет исключения Defender для драйвера и каталога `tools`.
- Сигнал срабатывает на каждый запрос, даже если его обработает не человек (например, режим Auto review).
- Без спикера, драйвера или Python сигнала не будет.

## Лицензия

Код — MIT. InpOut32/InpOutx64 © 2003–2015 Phil Gibbons и logix4u.net, MIT — см. [THIRD_PARTY_NOTICES.md](https://github.com/crazy-alert/dsh-beeper/blob/main/THIRD_PARTY_NOTICES.md).
