# Android Dev Environment with Termux

One command sets up a dev environment on Android. Tested on a Sony Xperia 1 VII.

## You need

- Install Termux from [GitHub](https://github.com/termux/termux-app/releases)
- Install the Termux:X11 APK with `sharedUid` in its name from the [nightly release](https://github.com/termux/termux-x11/releases/tag/nightly)

> The `sharedUid` APK shares a user ID with Termux, so it only works with Termux from GitHub

## 1. Keep Termux alive

Turn on **Disable child process restrictions** in Developer options

> Without it, Termux stops with `[Process completed (signal 9)]`

## 2. Install

In Termux, run:

```bash
curl -fsSL https://raw.githubusercontent.com/tienhnguyen-labs/termux-android-dev-environment/main/install.sh | bash
```

> When it finishes, install.sh prints the commands and how to use them

## 3. Feedback

Questions or problems? [Open an issue](https://github.com/tienhnguyen-labs/termux-android-dev-environment/issues)
