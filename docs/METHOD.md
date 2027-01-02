# How the app calculates

**This is a weak method, only better than nothing.** About 13 of 100 women get pregnant in the first year of typical use of a comparable calendar method, about 85 without contraception. This app itself has never been studied. See the warning in the [README](../README.md).

Principle: when in doubt, a day is red. It is only green if one of the rules below explicitly allows it. The logic is in `lib/engine.dart`, the tests are in `test/`.

## Why so many days are red

About six days per cycle are fertile: the five days before ovulation (that is how long sperm can survive) and the day of ovulation. But ovulation moves from cycle to cycle. If you do not measure it, you have to block every day it could fall on.

## 1. Strict mode (optional)

Green only after a confirmed temperature rise (section 3), until the next period could start. The calendar never makes a day green, not even at the start of the cycle. Without a thermometer every day stays red.

It is the safest setting and is turned on under “More”. With it off, which is the default, the calendar rules in section 2 apply as well.

## 2. Calendar (unless strict mode is on)

Based on cycle lengths, the distances between first days of bleeding (at most the last 12).

| | Rule |
|---|---|
| Last green day at the start | shortest cycle − 21, at most day 7 |
| Last red day | longest cycle − 9, day 19 at the earliest |
| Fewer than 6 cycles | no green by calendar |
| 6 to 11 cycles (learning) | calculated with at least the range 26 to 32 days, at most 5 green days at the start |
| Any cycle under 23 or over 35 days | no green by calendar |
| Variation over 10 days | no green by calendar |
| Distance over 90 days | learning starts again |
| Cycle longer than all before | red until the period is recorded |
| Bleeding less than 21 days after the last | no green days at the start (possibly bleeding between periods) |

You can enter the cycle length you know from before (shortest, mostly, longest). Ovulation, the next period and the most fertile days are then estimated with it instead of 28 days. Logged cycles replace it step by step, from the 6th on only they count. One exception, for safety: if you entered a shorter cycle than those logged, it keeps the first days of the cycle red until 12 cycles are logged. Below 23 days there is no green at the start at all during that time. The value never makes a day green.

With cycles under 23 days ovulation can come during or right after the period, so the calendar can hardly give green days. Temperature is needed then.

This is stricter than the classic calendar rule (shortest − 18, longest − 11) and never more generous than the Standard Days Method (days 8 to 19 red). The 23 to 35 day limit is the one the Persona monitor used.

## 3. Temperature

Basal temperature rises after ovulation. The rise counts as confirmed when

- three consecutive readings are above the six before them, and
- the third is at least 0.2 °C above. Otherwise a fourth has to be at least 0.1 °C above.

Days are green from the day **after** the last reading needed, even in the very first cycle. Readings marked as disturbed do not count.

If the temperature falls back again within nine days of the first high reading:

- From the first reading that is not above the six any more, days are **red**, that day included, until a reading is above them again. One slip costs only the days in between. Without a new reading it stays red, and the forecast is red too.
- After three such readings in a row the rise does not count at all (an infection, for example).

Later than that the temperature often sinks before the next period anyway, so a drop then changes nothing.

With at least six readings in a cycle, the calendar **no longer** gives green after ovulation, only the confirmed rise does.

The rule follows Sensiplan but is not Sensiplan: there, checking cervical mucus is mandatory, here it is optional.

## 4. Cervical mucus, LH test and ovulation pain

All three can only make days red, never green:

- Moist mucus, a positive LH test or ovulation pain ends the green days at the start immediately.
- After clear, stretchy mucus, a positive LH test or ovulation pain at least three more days stay red.

Ovulation pain can come before, during or after ovulation, so it never confirms that ovulation is over.

## 5. Unusual cycles

Illness, a lot of stress, a long journey or a clear change in breastfeeding can move ovulation, and the calendar cannot see that. A cycle marked as unusual gets no green by calendar, not even at the start. Only a confirmed temperature rise makes days green. Its length still counts for later cycles.

## 6. What is not part of the calculation

Length and strength of bleeding, pain, sex and notes say practically nothing about the next ovulation. They are only there for your records.

## 7. Forecast

A future day is only light green if it would be green for **every** possible start of the next periods.

## Simulation

`test/simulation_test.dart` runs 150 made-up women through 24 cycles each, with late ovulation (4 to 12 days) in 5 % of cycles and measurement errors. It counts how often a green day was in truth fertile:

| Variation of ovulation | | Green days | Cycles with at least one falsely green day |
|---|---|---|---|
| ±1 day | calendar only | 23 % | 1.3 % |
| | calendar and temperature | 41 % | 0.1 % |
| | **strict mode** | 32 % | 0.0 % |
| ±2 days | calendar only | 16 % | 1.3 % |
| | calendar and temperature | 37 % | 0.4 % |
| | **strict mode** | 31 % | 0.1 % |
| ±3 days | calendar only | 8 % | 1.1 % |
| | calendar and temperature | 33 % | 0.7 % |
| | **strict mode** | 29 % | 0.0 % |

0.0 % is rounded, not zero. This is a model, not a study. It shows how the methods compare, not a real pregnancy rate.

## Sources

- CDC, U.S. Selected Practice Recommendations 2024, [Standard Days Method](https://www.cdc.gov/contraception/hcp/usspr/standard-days-method.html): days 8 to 19, about 13 of 100 pregnancies in the first year of typical use
- CDC, [Contraceptive Effectiveness](https://www.cdc.gov/mmwr/preview/mmwrhtml/rr6304a5.htm): about 85 of 100 without contraception
- Frank-Herrmann et al. 2007 (Sensiplan): 0.4 with perfect and 1.6 to 1.8 with typical use, see [Symptothermale Methode](https://de.wikipedia.org/wiki/Symptothermale_Methode)
- [Persona monitor](https://de.clearblue.com/persona-verhuetungsmonitor): for cycles of 23 to 35 days
