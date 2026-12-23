<img src="assets/icon.png" width="96" align="left" alt="">

# Cycle Tracker

Zykluskalender mit roten und grünen Tagen für Android und iOS.<br clear="left">

**Rot** heißt: Eine Schwangerschaft ist möglich, nur geschützt. **Grün** heißt: nach den Regeln unfruchtbar.

<p>
<img src="docs/screens/heute-gruen.png" width="200" alt="Heute">
<img src="docs/screens/kalender.png" width="200" alt="Kalender">
<img src="docs/screens/zyklen.png" width="200" alt="Zyklen">
<img src="docs/screens/tag.png" width="200" alt="Tag eintragen">
</p>

> **Ohne Gewähr.** Privates Hilfsmittel, kein Medizinprodukt, keine Garantie gegen eine Schwangerschaft. Nicht geeignet in der Stillzeit, nach einer Geburt, nach dem Absetzen von Hormonen und in den Wechseljahren.

## Was sie kann

- Tagesfarbe, Zyklusring und Kalender mit Periode, Eisprung und Prognose
- Lernt aus den eigenen Zykluslängen, im Zweifel immer rot
- Wertet Basaltemperatur, Zervixschleim und LH-Teststreifen aus
- Blutung, Schmerzen, Sex und Notizen zum Mitschreiben
- Kein Konto, kein Server, keine Internet-Berechtigung. Übertragung aufs zweite Handy über „Daten teilen“

Wie gerechnet wird und wie gut das ist: [docs/METHODE.md](docs/METHODE.md)

## Installieren

Unter [Releases](../../releases/latest):

- **Android:** APK herunterladen und öffnen, „Installation aus unbekannter Quelle“ erlauben.
- **iOS:** Die IPA ist unsigniert und muss mit AltStore, Sideloadly o. Ä. über eine eigene Apple-ID installiert werden.

## Bauen

```bash
source tool/env.sh
flutter test
flutter build apk --release --target-platform android-arm,android-arm64
flutter build ios --release --no-codesign
```

`android/key.properties` und der Schlüssel liegen nicht im Repository. Updates lassen sich nur mit demselben Schlüssel über die alte Version installieren. Vor jedem Release die Nummer hinter dem `+` in `pubspec.yaml` erhöhen.

Bildschirmfotos neu erzeugen: `flutter test --update-goldens tool/screens_test.dart`
