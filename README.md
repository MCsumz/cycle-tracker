<img src="assets/icon.png" width="96" align="left" alt="">

# Cycle Tracker

Cycle calendar with red and green days for Android and iOS, in English, German and Hungarian.<br clear="left">

**Red** means pregnancy is possible, only with protection. **Green** means probably infertile according to the rules.

<p>
<img src="docs/screens/today-green.png" width="200" alt="Today">
<img src="docs/screens/calendar.png" width="200" alt="Calendar">
<img src="docs/screens/cycles.png" width="200" alt="Cycles">
<img src="docs/screens/day.png" width="200" alt="Log a day">
</p>

> [!WARNING]
> **This is not an effective method of contraception. It is only better than nothing.** The app is a hobby project, not a medical device. Nobody has tested, certified or studied it, and a green day can be wrong.
>
> | Out of 100 women, pregnant in the first year of typical use | |
> |---|---|
> | No contraception | about 85 |
> | **Calendar method comparable to this app** (Standard Days) | **about 13** |
> | Pill | about 7 |
> | IUD | under 1 |
>
> - **If you do not want to get pregnant, use a proven method** and ask a doctor or pharmacist.
> - Not suitable after a birth or while breastfeeding until cycles are regular again, after stopping hormones or during menopause.
> - It does not protect against infections.
>
> <sub>Sources: CDC, [no contraception](https://www.cdc.gov/mmwr/preview/mmwrhtml/rr6304a5.htm), [Standard Days Method](https://www.cdc.gov/contraception/hcp/usspr/standard-days-method.html), [pill and IUD](https://www.cdc.gov/contraception/about/index.html).</sub>

## Features

- Color of the day, cycle ring and calendar with period, ovulation and forecast
- Learns from your own cycle lengths, green days by calendar after 6 cycles, always red when in doubt
- Optional start value: your usual cycle length, until your own data takes over
- Optional strict mode: green only after a confirmed rise in basal temperature
- Evaluates basal temperature, cervical mucus, LH test strips and ovulation pain
- Mark a cycle as unusual (illness, stress, travel, change in breastfeeding): green only after a confirmed temperature rise
- Bleeding, pain, sex and notes for your records
- Statistics and fun facts from your own data: regularity, forecast accuracy, bleeding, measured ovulation
- Short explanation of what happens in the current phase
- After sex without safe protection on a red day (withdrawal counts as unprotected): until when the morning-after pill is possible. When the period is late: from when a pregnancy test is reliable
- One-page PDF for the doctor: cycles, bleeding, pain, measured ovulation, without sex and notes
- Optional per phone: reminders with neutral wording and an app lock with its own PIN plus fingerprint or Face ID
- Two phones, Android and iPhone mixed: automatic sync at home or transfer by QR code
- Backup as a JSON file or as text
- No account, no cloud, no tracking

How it calculates and how good that is: [docs/METHOD.md](docs/METHOD.md)

## Install

From [Releases](../../releases/latest):

- **Android:** download and open the APK, allow installation from unknown sources.
- **iOS:** the IPA is unsigned and has to be installed with your own Apple ID, for example with AltStore or Sideloadly.

## Two phones

**By QR code, no network needed:** on one phone *More > Show data as QR code*, on the other *More > Scan QR code*. Then the other way round. Longer histories are shown as a sequence of codes, just keep the camera on them.

**Automatically at home:** a small server on a computer at home (Linux with systemd, Python 3.8 or later) keeps both phones the same while they are in the home network and the app is open. Pull down on Today, Calendar or Cycles to sync right away.

```bash
git clone https://github.com/MCsumz/cycle-tracker.git
cd cycle-tracker/server
sudo sh install.sh
```

It asks for a passphrase and prints the address. Enter both on the first phone under *More > Automatic at home*. Then tap *Connect the second phone* and scan the code with the other one.

- Already running the ONT+ home server? Keep the data in its folder with `sudo sh install.sh /var/lib/ont-plus-sync/cycle-tracker ont-plus-sync`. The two stay separate.
- Data is encrypted on the phone (AES-256-GCM). The server stores only ciphertext and never sees the key.
- It uses port 47475. Do not open it to the internet.
- *More > Automatic at home* lists the last 5 uploads with time and device. The server needs version 0.4.1 or later for this, update it by running `sudo sh install.sh` again.
- Changes are merged per entry, the newer one wins. Both phones need the correct time.
- Forgot the passphrase? Delete everything in `/var/lib/cycle-tracker-sync` on the server, run `install.sh` again and reconnect both phones. The data is still on the phones.

## Privacy

Everything is stored on the phone. The app only connects to the home server you enter. Android's cloud backup is turned off for the app, so keep your own backup with *More > Save as file* (JSON, not encrypted) or a second phone.

## Build

```bash
source tool/env.sh
flutter test
flutter build apk --release --target-platform android-arm,android-arm64
flutter build ios --release --no-codesign
```

The sync tests start the real server and need `python3`. `android/key.properties` and the signing key are not in the repository. Updates only install over the old version if signed with the same key. Raise the number after the `+` in `pubspec.yaml` before each release.

Texts are in `lib/l10n/*.arb`. Recreate the screenshots with `flutter test --update-goldens tool/screens_test.dart`.

What changed in each version: [CHANGELOG.md](CHANGELOG.md).

## License

[MIT](LICENSE), without any warranty. The Roboto fonts in `assets/fonts` have [their own license](assets/fonts/Roboto_LICENSE.txt).
