# Changelog

Always update all phones: older versions may not know newer entries and could show green days where the current version shows red.

## 0.9.8 - 2027-01-02

- Stricter after a temperature rise: if the temperature drops again, days are red at once, until it is higher again. Until now they stayed green unless it was low three times in a row. No day is green that was not green before.
- Dark design: neutral dark grey instead of a brownish tone, also in the hint boxes.

## 0.9.7 - 2027-01-02

- Android: reminders stay. When the app was still open from the day before, a reminder could disappear the moment it came, so nobody saw it.
- Android: reminders come at the time you set. They could be up to an hour late.
- The reminder to measure goes away once today's temperature is logged.
- App lock: it also locks when the phone's clock was set back meanwhile.
- Android: no bright frame around the app when a keyboard is connected.
- The calculation is unchanged.

## 0.9.6 - 2027-01-02

- Dark design: errors are in a strong red instead of a pale pink, and messages at the bottom are dark grey instead of a glaring white bar.
- The calculation is unchanged.

## 0.9.5 - 2027-01-01

- The window of a day, and the one for updates, can be swiped down from anywhere, not only at the handle.
- iPhone: a tap beside the field closes the keyboard, on a button too.
- Calendar: the green check is now called *ovulation confirmed* instead of *measured*. It was never about single readings, those have the blue thermometer.
- The calculation is unchanged.

## 0.9.4 - 2027-01-01

- With the app lock on, going back no longer closes a page behind the PIN. A short look at a notification leaves the keyboard open.
- *What's new* shows all versions you have not installed yet, not only the newest one.
- The glass menu is less work for the phone, and it stays glass while a page slides over it.
- Android: the code that connects another phone can no longer be seen in screenshots, as it holds the key to your data.
- The calculation is unchanged.

## 0.9.3 - 2027-01-01

- Android: *Open* after an update should no longer leave the app open twice.
- The calculation is unchanged.

## 0.9.2 - 2027-01-01

- The keys for syncing now lie in the phone's own protected key storage instead of the app's settings. They move there by themselves and your phones stay connected.
- The calculation is unchanged.

## 0.9.1 - 2027-01-01

- Less work for the phone: cards are drawn more simply while scrolling, and the groups under *More* are prepared before you open them.
- A new color, or changing between light and dark, now switches at once.
- The calculation is unchanged.

## 0.9.0 - 2027-01-01

- Sync on the go: with a tunnel to your home server, phones now also stay the same away from home. Enter its address under *More > Several phones > Automatic sync*. Without one, everything stays as it was. The home server needs an update for this, see the README.
- At home the phones still connect directly. Your entries are encrypted either way.
- More than two phones can be connected.
- *More* is easier to take in: everything lies in groups that open with a tap. Strict mode and a special situation can be seen without opening them.
- At the end of *More*: which app this is, its version and who makes it.
- App lock: no more choosing between 4 and 6 digits. Type the PIN you want, after 4 digits a tick ends it. Your current PIN stays as it is.
- The calculation is unchanged.

## 0.8.7 - 2027-01-01

- App lock: the PIN can have 4 or 6 digits, and you can change it under *More*. Your current PIN stays as it is.
- The calculation is unchanged.

## 0.8.6 - 2026-12-31

- Updates: *Later* now also holds when a download was cut off before. Until now such a version could go on downloading by itself the next time you opened the app.
- The calculation is unchanged.

## 0.8.5 - 2026-12-31

- Updates: a new version now also shows up while the app is open, once, and not only when you start it or come back to it. If you have something else open or are typing, it waits until you are done.
- The calculation is unchanged.

## 0.8.4 - 2026-12-31

- Menu: tapping from the first page straight to the last, or back, the glass lens no longer jumps ahead and back at the start. It glides along with the pages all the way.
- The calculation is unchanged.

## 0.8.3 - 2026-12-31

- Updates: *Later* now puts off only that one version for three days, a newer one is offered right away. Closing the window without an answer brings it back the next time you start the app.
- It looks again after 5 minutes when you come back to the app, or after 1 minute if there was no connection.
- An update you installed by hand no longer keeps the next one from being offered.
- The calculation is unchanged.

## 0.8.2 - 2026-12-31

- Updates: the app now looks for a new version each time you open it, not just once a day. When you come back to it, every 15 minutes at most. *Later* and *Skip this version* work as before.
- The calculation is unchanged.

## 0.8.1 - 2026-12-31

- Syncing by pulling down: push the symbol up to put it away while it runs. The sync itself goes on.
- The log now lies in a small file of its own instead of the settings and keeps more. It measures how smoothly each page runs against the real speed of the screen, such as 120 Hz.
- The calculation is unchanged.

## 0.8.0 - 2026-12-29

- The menu is now real liquid glass on Android and iPhone: the page shines through, softly blurred, the edge bends the light like curved glass and the lens magnifies what is under it. One shader does all of it in a single step, so it stays light for the phone.
- *More > This phone only > Glass menu* turns it off. Phones without the needed graphics (older Android) keep the solid menu.
- The calculation is unchanged.

## 0.7.4 - 2026-12-29

- Updater: skipping a version deletes its download right away instead of keeping about 60 MB until the next version.
- The calculation is unchanged.

## 0.7.3 - 2026-12-29

- *More*, at the bottom: *Support the app* opens PayPal in the browser. Voluntary, it unlocks nothing and the app never asks.
- The calculation is unchanged.

## 0.7.2 - 2026-12-29

- Tapping a page further away in the menu now slides through all pages in between, and the lens moves in step. More pages take a little longer.
- The calculation is unchanged.

## 0.7.1 - 2026-12-29

- The update window shows what is new before you install. *Skip this version* asks again only for the next one.
- *More > What's new*: the changes of every version, also offline.
- *More*: updates, what's new and the log are together in one place. The log marks errors in red and is shared as a file.
- The calculation is unchanged.

## 0.7.0 - 2026-12-29

- Pages follow the finger: sliding the lens in the menu moves the pages along in real time, and swiping a page sideways moves the lens. In the calendar, swiping the days still changes the month.
- *More > This phone only*: seven app colors and a light, dark or system appearance. Red and green days keep their colors.
- *More*, at the bottom: who develops the app and a link to report a problem on GitHub.
- The calculation is unchanged.

## 0.6.2 - 2026-12-29

- Updater: a started update now finishes on its own. It keeps going when you leave the page or close the window, continues where it stopped after switching apps, losing the connection or closing the app, and opens the installer as soon as the app is open and unlocked again.
- *More > Log*: a technical log to copy or share for troubleshooting. It never contains entries and stays on the phone.
- The light on the ring is now 5 days long, without the thin track line.
- The calculation is unchanged.

## 0.6.1 - 2026-12-29

- The light on the ring now really circles: a small light with a tail on its own track just inside the ring, always visible, about 20 seconds per round.
- Less work for the graphics chip: soft light is drawn without blur, the menu on Android no longer blurs the page behind it, and slow animations no longer redraw at the full 120 Hz and stop when they are out of sight.
- The calculation is unchanged.

## 0.6.0 - 2026-12-29

- Updates: once a day the app looks for a new version on GitHub and tells you. *Later* asks again after 3 days. Android downloads the update, checks its SHA-256 and opens the installer, the iPhone opens the release on GitHub. Can be turned off under *More > Updates*.
- New menu made of glass: slide the lens with your finger or tap. The page runs through under it.
- The ring keeps still, only its light breathes slowly and wanders around. It no longer fades out completely.
- The calculation is unchanged.

## 0.5.3 - 2026-12-29

- Pull to sync can be cancelled: push back up a little before letting go. The button is filled with color while letting go would sync.
- The ring on the start page breathes slowly, and a soft light in the color of the day wanders around it.
- The calculation is unchanged.

## 0.5.2 - 2026-12-29

- The ring on the start page and today's day in the calendar keep glowing softly in the color of the day. Off when the phone's "remove animations" setting is on.
- The calculation is unchanged.

## 0.5.1 - 2026-12-29

- Switching tabs slides the pages sideways, and the selected icon pops with a short glow and a light tick.
- The ring builds up behind a glowing head with a trail of light, then today's day glows in its color.
- The status card glows in its color and a band of light runs across it once. Today's day in the calendar glows briefly.
- The calculation is unchanged.

## 0.5.0 - 2026-12-29

- Animations: the ring builds up day by day, calendar days pop up in a wave, charts draw themselves, cards slide in. Colors are right from the first moment. Off when the phone's "remove animations" setting is on.
- Short vibration when a day is saved, the PIN dots shake when the PIN is wrong.
- Android: the app switcher shows a preview again when the app lock is off. With the app lock on it stays empty.
- The calculation is unchanged.

## 0.4.4 - 2026-12-26

- Every green day now says "No guarantee" and that ovulation is *probably* over.
- Clearer disclaimer: hobby project, use at your own risk, no warranty, no liability.
- README rewritten in plain language. The calculation is unchanged.

## 0.4.3 - 2026-12-26

- The start screen says it first: not an effective method of contraception, only better than nothing. With numbers for comparison, and you have to confirm it.
- Green days are now called "probably infertile" instead of "infertile", in all three languages. The calculation is unchanged.

## 0.4.2 - 2026-12-25

- *Last uploads* shows the last 5 instead of 10.

## 0.4.1 - 2026-12-25

- *Last uploads* (More, Automatic at home): the last uploads to the home server with device, date and time. Needs the server from this version.

## 0.4.0 - 2026-12-23

- Statistics and fun facts on the Cycles page.
- Short explanation of the current phase on the start page.
- Usual cycle length: improves the estimates at the start, never makes a day green.
- Morning-after pill: until when it is possible after sex without safe protection on a red day.
- Late period: for how many days, and from when a pregnancy test is reliable.
- Withdrawal as its own choice for sex. It counts as unprotected.
- One-page PDF for the doctor.

## 0.3.4 - 2026-12-23

- Fixed: bleeding or pain logged on a single day before 0.3.3 now counts for the whole period and is no longer overwritten.

## 0.3.3 - 2026-12-23

- Bleeding and pain entered on a period day apply to the whole period, unless turned off for that day.

## 0.3.2 - 2026-12-23

- The ring on Today shows the number of every cycle day.
- Pull down in the calendar to sync, with a short message about the result.

## 0.3.1 - 2026-12-23

- Save all entries as a JSON file and import them again (merge or replace).

## 0.3.0 - 2026-12-23

- Unusual cycle (illness, stress, travel, change in breastfeeding): green only after a confirmed temperature rise.
- App lock with its own PIN, plus fingerprint or Face ID.
- Reminders with neutral wording.

## 0.2.4 - 2026-12-23

- Calendar icons on white with the same color on every day, clearer legend.

## 0.2.3 - 2026-12-23

- The most fertile days are marked in gold. Red and green are the same in light and dark mode.

## 0.2.2 - 2026-12-23

- Log ovulation pain. It can only make days red.

## 0.2.1 - 2026-12-23

- Strict mode is off by default. After 6 complete cycles there are green days by calendar, even without a thermometer.

## 0.2.0 - 2026-12-23

- Strict mode, the 23 to 35 day rule, two phones by home server or QR code, English, German and Hungarian.
- New data format that 0.1.0 cannot read.

## 0.1.0 - 2026-12-23

- First version, in German.
