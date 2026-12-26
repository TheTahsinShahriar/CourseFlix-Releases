# CourseFlix apps

CourseFlix is a library of courses with videos and lecture notes. Use it in the browser at [courseflix.tgclasses.com](https://courseflix.tgclasses.com), or install an app to also download videos and notes and open them offline.

**The apps are still being tested.** For now, only the team of CourseFlix can use them. Everyone else sees a message after the sign-in, and can use the site in a browser.

## Download

Get the newest files from the [latest release](https://github.com/TheTahsinShahriar/CourseFlix-Releases/releases/latest).

| Device | File | Downloads |
| --- | --- | --- |
| Windows 10 and 11 | `CourseFlix-Setup.exe` | ![Downloads of CourseFlix-Setup.exe](https://img.shields.io/github/downloads/TheTahsinShahriar/CourseFlix-Releases/CourseFlix-Setup.exe?displayAssetName=false&label=downloads) |
| Android phone or tablet | `CourseFlix-arm64-v8a.apk` | ![Downloads of CourseFlix-arm64-v8a.apk](https://img.shields.io/github/downloads/TheTahsinShahriar/CourseFlix-Releases/CourseFlix-arm64-v8a.apk?displayAssetName=false&label=downloads) |
| Old Android phone or tablet, 32-bit | `CourseFlix-armeabi-v7a.apk` | ![Downloads of CourseFlix-armeabi-v7a.apk](https://img.shields.io/github/downloads/TheTahsinShahriar/CourseFlix-Releases/CourseFlix-armeabi-v7a.apk?displayAssetName=false&label=downloads) |
| Google TV and Android TV, 32-bit. Suits most TVs | `CourseFlix-TV-armeabi-v7a.apk` | ![Downloads of CourseFlix-TV-armeabi-v7a.apk](https://img.shields.io/github/downloads/TheTahsinShahriar/CourseFlix-Releases/CourseFlix-TV-armeabi-v7a.apk?displayAssetName=false&label=downloads) |
| Google TV and Android TV, 64-bit | `CourseFlix-TV-arm64-v8a.apk` | ![Downloads of CourseFlix-TV-arm64-v8a.apk](https://img.shields.io/github/downloads/TheTahsinShahriar/CourseFlix-Releases/CourseFlix-TV-arm64-v8a.apk?displayAssetName=false&label=downloads) |

Admins of CourseFlix can also manage it from the terminal of Windows, macOS or Linux. The file `courseflix-cli.tgz` is that tool, and nobody else can sign in with it. It needs Node.js 22.4 or newer:

```
npm install --global --allow-remote=root https://github.com/TheTahsinShahriar/CourseFlix-Releases/releases/latest/download/courseflix-cli.tgz
courseflix login
```

The TV files also work on other TVs, sticks and boxes that run Android. If a file does not install, take the other one for the same kind of device.

The downloads include updates, because installed apps update themselves from the same files.

The Android apps need Android 8 or newer. There are no apps for iPhone, iPad, Mac, Linux, Samsung TVs or LG TVs. Use the site in a browser there.

## Install

**Windows:** Open `CourseFlix-Setup.exe`. Windows may say that the publisher is unknown, because the installer has no paid certificate. Choose "More info", then "Run anyway".

**Android phone or tablet:** Open the downloaded file. Android asks if your browser may install apps. Allow it, go back and press "Install".

**TV:** Open the release page in a browser on the TV, or send the file there from your phone. Open it, and allow the app that opens it to install apps.

## Updates

The apps look for new versions here and update themselves. Android may ask you to confirm an update. `courseflix update` does the same for the command line tool.

## Check a file

[apps.json](https://github.com/TheTahsinShahriar/CourseFlix-Releases/releases/latest/download/apps.json) lists the SHA-256 checksum of every file in the latest release. Compare it with the checksum of your download:

- **Windows:** `Get-FileHash CourseFlix-Setup.exe` in PowerShell
- **Linux:** `sha256sum CourseFlix-arm64-v8a.apk`
- **Mac:** `shasum -a 256 CourseFlix-arm64-v8a.apk`

## How the releases are built

[GitHub Actions](.github/workflows/release.yml) looks for a new version once a day. When the apps changed, it tests and builds them, signs the Android apps and publishes all files here. The source code is not public.
