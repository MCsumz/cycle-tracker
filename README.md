<p align="center"><img src="assets/icon.png" width="96" alt=""></p>

<h1 align="center">Cycle Tracker</h1>

<p align="center">A period calendar for Android and iPhone that colors each day red or green.<br>
Free, no account, no ads, no tracking. In English, German and Hungarian.</p>

> [!WARNING]
> **This is not an effective method of contraception. It is only better than nothing.** The app is a hobby project, not a medical device. No doctor, authority or study has checked it, and a green day can be wrong.
>
> | Method | Pregnant per 100 women in the first year of typical use |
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

<p align="center">
<img src="docs/readme/today.png" width="200" alt="Today">
<img src="docs/readme/calendar.png" width="200" alt="Calendar">
<img src="docs/readme/cycles.png" width="200" alt="Cycles">
<img src="docs/readme/day.png" width="200" alt="Log a day">
</p>
<p align="center">
<img src="docs/readme/today-dark.png" width="200" alt="Today in dark mode">
<img src="docs/readme/colors.png" width="200" alt="App colors">
<img src="docs/readme/update.png" width="200" alt="Update with what is new">
<img src="docs/readme/changes.png" width="200" alt="What's new">
</p>

## What the colors mean

| Color | Meaning |
|---|---|
| 🟥 **Red** | You can get pregnant. Only with protection. |
| 🟩 **Green** | Pregnancy is *unlikely* by the app's rules. **Unlikely, not impossible.** |
| **Faded** | Only a forecast. It can still change. |

When the app is unsure, the day is red.

## How it works, in short

1. **Enter your periods.** The app learns how long your cycles are.
2. **For the first 6 cycles** every day stays red, because the app knows too little. Only a confirmed temperature rise (step 4) can make a day green earlier.
3. **After that,** days at the start and end of the cycle can turn green by the calendar.
4. **It gets better with a thermometer.** Measure your temperature every morning before getting up. After ovulation it rises a little, and that shows the fertile days are probably over.

For the most caution turn on **strict mode** under *More*: then only the temperature can make a day green.

The exact rules and their limits: [docs/METHOD.md](docs/METHOD.md)

## What else it can do

- **Forecast** for the next period and ovulation
- **Diary** for bleeding, pain, sex and notes, plus cervical mucus, ovulation tests and ovulation pain, which can only make days red, never green
- **Unusual cycle:** mark it after illness, stress or a long journey, and the calendar gives no green days in it
- **After unprotected sex on a red day:** shows until when the morning-after pill is possible
- **Late period:** shows from when a pregnancy test is reliable
- **Statistics** from your own data, and a one-page **PDF for the doctor** (without sex and notes)
- **Reminders** with neutral wording, and an **app lock** with PIN, fingerprint or Face ID
- **Two or more phones,** Android and iPhone mixed, kept the same at home, on the go or by QR code
- **Backup** as a file
- **Your look:** seven app colors, light or dark, and a menu of liquid glass. Red and green days always keep their colors

## Install

Download the newest version from [Releases](../../releases/latest):

- **Android:** open the APK on the phone and allow installation from unknown sources.
- **iPhone:** the IPA is unsigned. You have to install it with your own Apple ID, for example with SideStore, AltStore or Sideloadly.

**Updates:** the app looks for a new version each time you open it and every 5 minutes while it is open, and shows you what is new. You can always choose *Later* or skip a version. On Android it downloads the update, checks it and opens the installer. If you switch apps or lose the connection, it continues where it stopped. On the iPhone it opens the release on GitHub, and you install the new IPA yourself as above.

## Several phones

**By QR code, no network needed:** on one phone *More > Several phones > Show data as QR code*, on the other *More > Several phones > Scan QR code*. Then the other way round. Longer histories are shown as a sequence of codes, just keep the camera on them.

**Automatically:** a small server on a computer at home (Linux with systemd, Python 3.8 or later) keeps all phones the same while the app is open, at home and, if you want, [on the go](#on-the-go). Pull down on Today, Calendar or Cycles to sync right away.

```bash
git clone https://github.com/MCsumz/cycle-tracker.git
cd cycle-tracker/server
sudo sh install.sh
```

It asks for a passphrase and prints the address. Enter both on the first phone under *More > Several phones > Automatic sync*. Then tap *Connect another phone* and scan the code with each of the others.

- Already running the ONT+ home server? Keep the data in its folder with `sudo sh install.sh /var/lib/ont-plus-sync/cycle-tracker ont-plus-sync`. The two stay separate.
- Data is encrypted on the phone (AES-256-GCM). The server stores only ciphertext and never sees the key. On the phone the keys lie in its own key storage (Android Keystore, iPhone keychain), which no backup includes.
- It uses port 47475. Do not open it to the internet.
- *More > Several phones > Automatic sync* lists the last 5 uploads with time and device. The server needs version 0.4.1 or later for this, update it by running `sudo sh install.sh` again.
- Changes are merged per entry, the newer one wins. All phones need the correct time.
- Forgot the passphrase? Delete everything in `/var/lib/cycle-tracker-sync` on the server, run `install.sh` again and reconnect all phones. The data is still on the phones.

### On the go

This is optional. A tunnel on the same computer, such as Cloudflare's, leads a public address to the server. No port of your router has to be opened.

1. Server and phones need version 0.9.0 or later. Update the server with `sudo sh install.sh`, it keeps everything.
2. In the tunnel, let a name of your own lead to `http://localhost:48475`. That port can only be reached from the computer itself. Put no login page and no bot check in front of it, the app cannot answer them.
3. On one phone, enter the name under *More > Several phones > Automatic sync > Address for on the go*. Do the same on the others, or let them scan the connection code again.

- The app tries the home network first and takes the tunnel only if the server is not found there. On the go it looks for changes once a minute instead of every 10 seconds.
- Whoever runs the tunnel sees that a phone syncs, when, from which IP address, how much, and whether it is an Android phone or an iPhone. Your entries are encrypted on the phone with a key made from the passphrase. **Choose a long passphrase:** someone who sees the encrypted data could try out short ones.
- Strangers only get an empty page (404). After 10 wrong attempts within 10 minutes nobody gets in through the tunnel for a while. At home it goes on.

## Privacy

Everything stays on your phone. The app connects to only two things: the home server you enter yourself, if you use one (on the go through [your own tunnel](#on-the-go), if you set one up), and GitHub, each time you open the app and every 5 minutes while it is open, to look for a new version. Your entries are never part of that, but GitHub sees your IP address like any website. You can turn it off under *More > About the app > Updates*. The links for reporting a problem and for supporting the app only open your browser when you tap them. The technical log under *More > About the app > Log* never contains entries and stays on the phone until you share it. Android's cloud backup is turned off for the app, so make your own backup with *More > Backup > Save as file*. That file is not encrypted, so keep it private.

## Disclaimer

**No warranty, no liability. You use this app at your own risk.**

- It is a hobby project by one person. It is **not a medical device** and has not been checked, certified or approved by any doctor, authority or study.
- It **can be wrong**: through a bug, a wrong entry, or because your body does not follow the calendar.
- It gives **no medical advice** and does not replace a doctor. Dates for the morning-after pill and pregnancy tests are only for orientation. If in doubt, ask a pharmacy or a doctor right away.
- As far as the law allows, the author is **not liable** for anything that results from using it, including a pregnancy.

## For developers

```bash
source tool/env.sh
flutter test
flutter build apk --release --target-platform android-arm,android-arm64
flutter build ios --release --no-codesign
```

The sync tests start the real server and need `python3`. `android/key.properties` and the signing key are not in the repository. Updates only install over the old version if signed with the same key. Raise the number after the `+` in `pubspec.yaml` before each release. `sh tool/release.sh` tests, builds and publishes a version.

Texts are in `lib/l10n/*.arb`. `sh tool/readme_screens.sh` recreates the pictures in this README (needs a Mac, as only the real app can draw the glass menu), `flutter test --update-goldens tool/screens_test.dart` the test screenshots in `docs/screens`.

What changed in each version: [CHANGELOG.md](CHANGELOG.md).

## Problems and ideas

Open an [issue](../../issues/new). It helps to add the log from *More > About the app > Log*. Issues are public, so please do not include any personal data or cycle entries.

## Support

The app is free and stays that way, with every feature. If you like it, you can [give something via PayPal](https://www.paypal.me/MCsumzz). This is voluntary and unlocks nothing.

## License

[MIT](LICENSE). The Roboto fonts in `assets/fonts` have [their own license](assets/fonts/Roboto_LICENSE.txt).
