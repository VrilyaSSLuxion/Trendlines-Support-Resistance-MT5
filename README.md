# Trendlines, Support & Resistance (TSR) – MetaTrader 5

Zeichnet Trendlinien und Support/Resistance-Zonen von selbst und gibt **BUY- und SELL-Signale**, wenn der Kurs sie bricht. Vorlage ist der TradingView-Indikator [Trend Lines, Supports and Resistances](https://de.tradingview.com/v/47hbpISG/) von ismailcarlik ([meine TradingView-Version](https://de.tradingview.com/v/LAUkBvmC/)). BUY/SELL-Einstiege mit Stop und Ziel, Positions-Boxen, Dashboard, Backtest-Tabelle, Kerzen-Countdown und der EA sind hier dazugekommen.

[![Trendlines, Support & Resistance V2](bilder/infokarte-tsr-v2.png)](https://github.com/VrilyaSSLuxion/Trendlines-Support-Resistance-MT5/releases/tag/v2)

> Keine Anlageberatung. Alle Ergebnisse sind Rückrechnungen und sagen nichts über die Zukunft aus. Die Chart-Ausschnitte sind Beispiele.

## Welche Datei brauche ich?

| Datei | Wofür | Download |
|---|---|---|
| **TSR V2** | Indikator mit fünf Signalarten, fünf Filtern und mehr Ausstiegen | [EX5](https://github.com/VrilyaSSLuxion/Trendlines-Support-Resistance-MT5/releases/download/v2/TSR-V2.ex5) · [Quellcode MQ5](https://github.com/VrilyaSSLuxion/Trendlines-Support-Resistance-MT5/releases/download/v2/TSR-V2.mq5) |
| **TSR V1** | Indikator, Linien und Zonen wie im Original, Signale beim Bruch | [EX5](https://github.com/VrilyaSSLuxion/Trendlines-Support-Resistance-MT5/releases/download/v1/TSR-V1.ex5) · [Quellcode MQ5](https://github.com/VrilyaSSLuxion/Trendlines-Support-Resistance-MT5/releases/download/v1/TSR-V1.mq5) |
| **TSR EA V1** | handelt die Signale von V2 automatisch, **nur auf Demo-Konten** | [EX5](https://github.com/VrilyaSSLuxion/Trendlines-Support-Resistance-MT5/releases/download/ea-v1/TSR-EA-V1.ex5) · [Quellcode MQ5](https://github.com/VrilyaSSLuxion/Trendlines-Support-Resistance-MT5/releases/download/ea-v1/TSR-EA-V1.mq5) |

Einrichten:

1. In MT5 auf **Datei → Dateiordner öffnen** klicken. Indikatoren kommen nach `MQL5\Indicators`, der EA nach `MQL5\Experts`.
2. Im **Navigator** mit der rechten Maustaste auf „Indikatoren“ oder „Expert Advisors“ klicken und **Aktualisieren** wählen.
3. In den Chart ziehen. Alle Einstellungen stehen im Reiter „Eingaben“.

## Signale und Boxen

![Bitcoin, 1 Stunde](bilder/tsr-v2-btc.png)

- **Trendlinien** verbinden die letzten drei Hochs oder Tiefs, **Zonen** liegen an markanten Hochs und Tiefs. Einstellungen und Werkswerte sind wie im Original (Pivot Länge 20).
- **SELL**, wenn eine Kerze unter einem Support oder einer Aufwärtslinie schließt. **BUY** umgekehrt an Resistance oder Abwärtslinie. Beide Signalarten lassen sich einzeln abschalten.
- Ein Hoch oder Tief steht erst **20 Kerzen später** fest. Linien und Zonen zeigen immer den Stand von jetzt und verschwinden nach einem Bruch. **Signale bleiben:** Sie stehen bei Kerzenschluss fest und werden nur mit damals bekannten Kursen berechnet.
- Einstieg ist die Eröffnung der nächsten Kerze. Ab Werk liegt der Stop hinter dem Hoch oder Tief der letzten 10 Kerzen, das Ziel bei 1:2. Wählbar sind auch Gegensignal als Ausstieg, ATR-Stop und Stop an der Signalkerze.
- Gerechnet wird mit einem Trade gleichzeitig. Trifft eine Kerze Stop und Ziel, zählt das als Verlust.
- **Altes Signal anklicken** öffnet seine Box, noch ein Klick schließt sie.
- **Knopfleiste** im Chart: Linien, Signale, Box und Zeit einzeln ausblenden oder alles auf einmal.
- Die Backtest-Tabelle vergleicht die Ausstiege im eigenen Chart und zeigt das Ergebnis je Signalart.
- Der Countdown steht neben der laufenden Kerze und zeigt mehrere Zeitebenen.

## Neu in V2

Alles ist ab Werk **aus**. Dann sind die Signale gleich wie in V1.

| Schalter | Was er tut |
|---|---|
| Signal: Abprall | Kurs berührt Zone oder Linie und dreht |
| Signal: Fehlausbruch | Kurs sticht durch die Zone und schließt wieder zurück |
| Signal: Bruch mit Retest | Einstieg erst, wenn der Kurs an die gebrochene Zone zurückkommt |
| Filter 1: höhere Zeitebene | Der Kurs muss dort auf der richtigen Seite der EMA 50 liegen (15 min → 1h, 1h → 4h, 4h → Tag) |
| Filter 2 bis 4 | ADX, EMA mit eigener Länge, Volumen |
| Filter 5: Berührungen | Zone oder Linie muss mindestens X-mal berührt worden sein |
| Richtung | beide, nur Long oder nur Short |
| Stop und Ziel | zusätzlich Stop hinter der Zone, Ziel an der nächsten Zone, drei Teilziele TP1 bis TP3 |

Dazu zeigt das Dashboard den Trend von fünf weiteren Zeitebenen.

## EA: nur für Demo-Konten

- Auf einem echten Konto handelt der EA nicht. Das ist fest eingebaut und keine Einstellung.
- Eine Position je Symbol und Magic, immer mit Stop beim Broker. Kein Nachkaufen, kein Martingale.
- Ausstieg: festes Ziel (voreingestellt), Gegensignal oder nächste Zone. Die drei Teilziele gibt es nur im Indikator.
- Positionsgröße: 0,5 % Risiko je Trade (voreingestellt) oder feste Lotgröße. Wäre schon die kleinste Lotgröße mehr Risiko als eingestellt, lässt er den Trade aus.
- Schutz: Grenze für Spread und Tagesverlust, Handelszeiten, auf Wunsch Stop auf Einstieg.
- Knopf EIN/AUS im Chart. Er stoppt neue Trades, der Ausstieg einer offenen Position läuft weiter.
- Der Indikator V2 steckt schon in der EX5-Datei. Wer den EA selbst kompiliert, legt vorher `TSR-V2.ex5` nach `MQL5\Indicators`.

## Ehrliches Ergebnis

Ein verlässlicher Vorteil ist **nicht nachgewiesen**. August 2022 bis Dezember 2026, Kurse von MT5, Ziel 1:2. Ergebnis je Trade in R nach Spread (1 R = Abstand zum Stop), in Klammern die Anzahl der Trades:

| Markt | Einstellung | Treffer | gesamt | bis Dezember 2024 | ab Januar 2025 | nur Long | nur Short |
|---|---|---|---|---|---|---|---|
| Gold 15 min | Werkseinstellung | 34,5 % | −0,09 (556) | −0,23 | +0,05 | +0,07 | −0,27 |
| Gold 15 min | + Filter höhere Zeitebene | 37,5 % | +0,01 (475) | −0,12 | +0,14 | +0,13 | −0,14 |
| Gold 1h | Werkseinstellung | 33,7 % | −0,04 (169) | −0,02 | −0,06 | +0,18 | −0,32 |
| Gold 1h | + Filter höhere Zeitebene | 38,5 % | +0,10 (148) | +0,11 | +0,10 | +0,28 | −0,17 |
| Gold 4h | Werkseinstellung | 52,9 % | +0,55 (34) | +0,23 | +1,61 | +0,81 | −0,29 |
| Gold 4h | + Filter höhere Zeitebene | 54,5 % | +0,61 (33) | +0,30 | +0,99 | +0,72 | +0,32 |
| BTC 15 min | Werkseinstellung | 35,6 % | +0,03 (812) | +0,01 | +0,05 | +0,05 | +0,01 |
| BTC 15 min | + Filter höhere Zeitebene | 36,4 % | +0,06 (692) | +0,04 | +0,08 | +0,07 | +0,05 |
| BTC 1h | Werkseinstellung | 35,3 % | +0,04 (235) | +0,05 | +0,03 | +0,04 | +0,05 |
| BTC 1h | + Filter höhere Zeitebene | 36,6 % | +0,08 (213) | +0,01 | +0,16 | +0,16 | 0,00 |
| BTC 4h | Werkseinstellung | 34,2 % | +0,02 (79) | −0,01 | +0,06 | −0,08 | +0,13 |
| BTC 4h | + Filter höhere Zeitebene | 34,0 % | +0,01 (53) | −0,09 | +0,10 | −0,07 | +0,12 |

Die Signalarten einzeln, alle sechs Charts zusammen:

| Signal | ohne Filter | mit Filter höhere Zeitebene |
|---|---|---|
| Support/Resistance-Bruch | +0,07 (1.358) | **+0,08 (1.296)** |
| Trendlinien-Bruch | −0,01 (1.376) | +0,03 (979) |
| Bruch mit Retest | −0,05 (1.010) | −0,03 (975) |
| Fehlausbruch | −0,14 (1.678) | −0,40 (81) |
| Abprall | −0,30 (2.884) | −0,35 (419) |

Was man daraus lesen kann:

- **Am besten war der Bruch von Support/Resistance mit Filter 1.** Er lag auf allen sechs Charts im Plus, aber nur knapp. Beim Ausprobieren vieler Varianten sieht eine davon leicht zufällig gut aus.
- **Abprall und Fehlausbruch waren klar im Minus.** Sie sind zum Ausprobieren dabei und ab Werk aus.
- **Der Filter hat die Werkseinstellung auf fünf von sechs Charts verbessert**, der Abstand ist klein.
- **Gold Short war in der Werkseinstellung überall im Minus.** Gold ist in dieser Zeit stark gestiegen. In einem anderen Markt kann der Gewinn aus Long wegfallen.
- Gold 4h hat nur 34 Trades. Das ist zu wenig für eine Aussage.
- Gebühren und Swap sind nicht enthalten. Für BTC sind mindestens 19 USD Spread gerechnet, weil er in den Kursdaten oft fehlt.

EA im Strategietester (Ziel 1:2, 0,5 % Risiko je Trade, Testkonto 100.000 USD, Daten von RoboForex, Januar 2025 bis 17. Dezember 2026, Modell „1 Minute OHLC“):

| Markt | Einstellung | Trades | Ergebnis | Profitfaktor | größter Rückgang |
|---|---|---|---|---|---|
| Gold 1h | Werkseinstellung | 84 | −2,1 % | 0,92 | 6,9 % |
| Gold 1h | + Filter höhere Zeitebene | 76 | +3,6 % | 1,16 | 6,6 % |
| Gold 4h | Werkseinstellung | 20 | +4,1 % | 1,91 | 2,0 % |
| BTC 1h | Werkseinstellung | 112 | −3,1 % | 0,92 | 10,2 % |
| BTC 1h | + Filter höhere Zeitebene | 100 | +2,7 % | 1,09 | 5,6 % |
| BTC 4h | Werkseinstellung | 32 | +1,2 % | 1,13 | 3,1 % |

Bei BTC hatte der Tester nur 43 % Datenqualität.

## Für eigene EAs

```mql5
int h=iCustom(_Symbol,_Period,"TSR-V2",true);         // true = nur rechnen, nichts zeichnen
```

Ab Kerze 1 lesen. Alle Signale stehen im Puffer, auch solche während eines offenen Trades.

| Puffer | Inhalt |
|---|---|
| 0 / 1 | Hoch-Pivot / Tief-Pivot (steht erst nach der Pivot Länge fest) |
| 2 / 3 | nächster Support / nächste Resistance |
| 4 | Trendlinien: 1 = nur Aufwärtslinien gültig, −1 = nur Abwärtslinien |
| 5 / 6 | BUY / SELL (1 oder 0) |
| 7 / 8 | Stop-Loss zum Signal / ATR 14 |
| 9 | Signalart: 1 Trendlinie, 2 Support/Resistance, 4 Abprall, 8 Fehlausbruch, 16 Retest (Summe, wenn mehrere) |
| 10 | Signal ohne Filter (1, −1 oder 0) |
| 11 / 12 | nur V2: Trend der höheren Zeitebene (`EMPTY_VALUE` = Verlauf fehlt noch) / Ziel an der nächsten Zone |

## Versionen

Jede Version ist ein eigener Commit mit Tag und eigenem [Release](https://github.com/VrilyaSSLuxion/Trendlines-Support-Resistance-MT5/releases).

| Version | Datum | Inhalt |
|---|---|---|
| **V1** (`v1`) | 31.12.2026 | Trendlinien und Zonen wie im Original, Signale beim Bruch, Boxen, Knopfleiste, Dashboard, Backtest-Tabelle, Countdown, Alarme |
| **V2** (`v2`) | 31.12.2026 | drei weitere Signalarten, fünf Filter, Stop hinter der Zone, Ziel an der nächsten Zone, TP1 bis TP3, weitere Zeitebenen |
| **EA V1** (`ea-v1`) | 31.12.2026 | handelt die Signale von V2, nur auf Demo-Konten |

Geprüft:

- Die Rechenregeln für Pivots, Linien und Zonen wurden auf drei Charts mit dem Original in TradingView verglichen. Pivots und Trendlinien stimmten überein. Drei Zonen begannen vor den geladenen Kerzen und ließen sich nicht vergleichen.
- Linien, Zonen, Signale, Stops und Filter in MT5 wurden in zehn Einstellungen auf Gold und BTC mit einer getrennten Nachrechnung in Python verglichen, die festen Ziele der Backtest-Tabelle für Gold 1h ebenso. Alles stimmte überein.
- Im Strategietester passten alle 586 Einstiege des EA aus acht Läufen zu den nachgerechneten Signalen.

Nicht geprüft: der EA mit Live-Kursen auf einem Demo-Konto und die Alarme.

## Herkunft und Lizenz

- Berechnung der Linien und Zonen: [Trend Lines, Supports and Resistances](https://de.tradingview.com/v/47hbpISG/) von ismailcarlik. Alles andere gehört nicht zum Original.
- Lizenz: [Mozilla Public License 2.0](LICENSE), wie das Original.
- Verwandt: [Optimized Trend Tracker](https://github.com/VrilyaSSLuxion/Optimized-Trend-Tracker-MT5) · [TA Helper](https://github.com/VrilyaSSLuxion/TA-Helper-MT5) · [VuManChu Cipher B](https://github.com/VrilyaSSLuxion/VuManChu-Cipher-B-MT5) · [SMC Lite](https://github.com/VrilyaSSLuxion/SMC-Lite-MT5)

Meine Webseite: [Trading Tools](https://vrilyassluxion.github.io/tools/?bereich=metatrader) · [Indikatoren](https://vrilyassluxion.github.io/indikatoren/)
