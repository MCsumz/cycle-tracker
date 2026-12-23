# Wie die App rechnet

Grundsatz: Im Zweifel ist ein Tag rot. Grün gibt es nur, wenn eine der Regeln unten es ausdrücklich erlaubt. Der Rechenkern steht in `lib/engine.dart`, die Tests in `test/`.

## Warum so viele Tage rot sind

Fruchtbar sind rund sechs Tage pro Zyklus: die fünf Tage vor dem Eisprung (so lange können Spermien überleben) und der Tag des Eisprungs. Der Eisprung verschiebt sich aber von Zyklus zu Zyklus. Wer ihn nicht misst, muss alle Tage sperren, an denen er liegen könnte.

## 1. Kalender

Grundlage sind die Zykluslängen, also die Abstände zwischen den ersten Blutungstagen (höchstens die letzten 12).

| | Regel |
|---|---|
| Letzter grüner Tag am Anfang | kürzester Zyklus − 21, höchstens Tag 7 |
| Letzter roter Tag | längster Zyklus − 9, frühestens Tag 19 |
| Unter 6 Zyklen | kein Grün nach Kalender |
| 6 bis 11 Zyklen (Lernphase) | es wird mindestens mit der Spanne 26 bis 32 Tage gerechnet, am Anfang höchstens 5 grüne Tage |
| Schwankung über 10 Tage | kein Grün nach Kalender |
| Zwei oder mehr Abstände unter 15 oder über 60 Tagen | kein Grün nach Kalender |
| Abstand über 90 Tage | Lernphase beginnt neu |
| Zyklus länger als alle bisherigen | rot, bis die Periode eingetragen ist |
| Blutung weniger als 21 Tage nach der letzten | keine grünen Tage am Anfang (mögliche Zwischenblutung) |

Das ist strenger als die klassische Kalenderregel (kürzester − 18, längster − 11) und nie großzügiger als die Standard-Days-Methode (Tag 8 bis 19 rot).

## 2. Temperatur

Nach dem Eisprung steigt die Basaltemperatur. Der Anstieg gilt als bestätigt, wenn

- drei aufeinanderfolgende Messungen über den sechs davor liegen und
- die dritte mindestens 0,2 °C darüber liegt. Sonst muss eine vierte mindestens 0,1 °C darüber liegen.

Grün ist es ab dem Tag **nach** der letzten nötigen Messung, auch schon im ersten Zyklus. Als gestört markierte Messungen zählen nicht. Fällt die Temperatur wieder zurück, gilt der Anstieg nicht (z. B. Infekt).

Wer in einem Zyklus mindestens sechsmal gemessen hat, bekommt nach dem Eisprung **kein** Grün vom Kalender mehr, sondern nur noch vom bestätigten Anstieg.

Die Regel folgt Sensiplan, ist aber nicht Sensiplan: Dort gehört die Kontrolle durch den Zervixschleim fest dazu, hier ist sie freiwillig.

## 3. Zervixschleim und LH-Test

Beide können nur Tage rot machen, nie grün:

- Feuchter Schleim oder ein positiver LH-Test beendet die grünen Tage am Anfang sofort.
- Nach glasig-dehnbarem Schleim oder positivem LH-Test bleiben mindestens drei weitere Tage rot.

## 4. Was nicht in die Rechnung eingeht

Dauer und Stärke der Blutung, Schmerzen, Sex und Notizen sagen über den nächsten Eisprung praktisch nichts aus. Sie sind nur zum Mitschreiben da.

## 5. Prognose

Ein künftiger Tag ist nur dann hellgrün, wenn er es für **jeden** denkbaren Beginn der nächsten Perioden wäre. Weiter als rund zwei Zyklen im Voraus gibt es keine Aussage.

## Simulation

`test/simulation_test.dart` rechnet 150 erfundene Frauen über je 24 Zyklen durch, mit verspätetem Eisprung (4 bis 12 Tage) in 5 % der Zyklen und Messfehlern. Gezählt wird, wie oft ein grüner Tag in Wahrheit fruchtbar war:

| Schwankung des Eisprungs | | grüne Tage | Zyklen mit mindestens einem falsch grünen Tag |
|---|---|---|---|
| ±1 Tag | nur Kalender | 26 % | 1,6 % |
| | mit Temperatur | 43 % | 0,1 % |
| ±2 Tage | nur Kalender | 20 % | 1,7 % |
| | mit Temperatur | 38 % | 0,4 % |
| ±3 Tage | nur Kalender | 12 % | 1,9 % |
| | mit Temperatur | 33 % | 0,8 % |

Das ist ein Rechenmodell, keine Studie. Es zeigt, welche Methode wie viel besser ist, aber keine echte Schwangerschaftsrate.

## Quellen

- CDC, U.S. Selected Practice Recommendations 2024, [Standard Days Method](https://www.cdc.gov/contraception/hcp/usspr/standard-days-method.html): Tag 8 bis 19, etwa 13 von 100 Schwangerschaften im ersten Jahr bei typischer Anwendung
- Frank-Herrmann et al. 2007 (Sensiplan): 0,4 bei korrekter und 1,6 bis 1,8 bei typischer Anwendung, siehe [Symptothermale Methode](https://de.wikipedia.org/wiki/Symptothermale_Methode)
