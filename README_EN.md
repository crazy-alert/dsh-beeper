# Beeper

Beeps the motherboard PC speaker whenever DeepSeek Harness (DSH) asks you to answer: a tool approval or an agent question, in any session of the profile.

**Русский:** [README.md](https://github.com/crazy-alert/dsh-beeper/blob/main/README.md)

## How it works

The plugin listens to `approval/request` and `user-questions/request` and plays a short tone through `pcspk.py`. The tone never delays or changes the request. Repeated prompts within 0.7 s stay silent.

## Requirements

- Windows x64 and a PC speaker connected to `SPEAK±` (`F_PANEL`).
- The [InpOutx64](https://www.highrez.co.uk/downloads/inpout32/) driver.
- Python 3 on `PATH` (or a path to `python.exe` in the `python` setting).

## Installation

1. In DSH open **Plugins → Discover → Add index source** and add the index:
   `https://crazy-alert.github.io/dsh-beeper/market/index.json`
2. Install and enable **Beeper**.
3. Install the driver (Administrator PowerShell):

   ```powershell
   git clone https://github.com/crazy-alert/dsh-beeper
   cd dsh-beeper
   powershell -ExecutionPolicy Bypass -File tools\install-driver.ps1
   ```

   Skip this step when InpOutx64 is already installed. To remove it, use `tools\uninstall-driver.ps1`.
4. Check from the plugin folder: `python pcspk.py test`.

## Settings

The `beeper` row in the profile's `cordis.patch.yml`:

| Field | Default | Purpose |
|---|---|---|
| `python` | `python` | Path to `python.exe`. |
| `debounceMs` | `700` | Minimum milliseconds between beeps. |
| `approvals` | `true` | Beep on a tool approval request. |
| `questions` | `true` | Beep on a user question. |

## Limitations

- Windows only, and only a real PC speaker, not speakers or headphones.
- InpOutx64 is a third-party driver that exposes raw port I/O to local processes. It weakens kernel isolation; install it deliberately. On systems with Secure Boot the driver may refuse to load.
- The driver installer adds Defender exclusions for the driver and the `tools` directory.
- The plugin beeps on every request, even when a machine answers it (for example, in Auto review mode).
- Without a PC speaker, the driver, or Python there will be no sound.

## License

Code is MIT-licensed. InpOut32/InpOutx64 © 2003–2015 Phil Gibbons and logix4u.net, MIT — see [THIRD_PARTY_NOTICES.md](https://github.com/crazy-alert/dsh-beeper/blob/main/THIRD_PARTY_NOTICES.md).
