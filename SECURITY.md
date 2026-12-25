# Security policy

Please report security issues privately through GitHub's **Report a vulnerability**
button on this repository's Security tab instead of opening a public issue.

Beeper drives the PC speaker through the third-party InpOutx64 kernel driver.
That driver provides generic port I/O to local processes and needs administrator
rights to install. It is the main attack surface this project adds; see the
limitations in the README and remove it with `tools/uninstall-driver.ps1` when it
is no longer needed.
