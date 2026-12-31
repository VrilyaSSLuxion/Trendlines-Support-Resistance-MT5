//+------------------------------------------------------------------+
//| TSR-V2.mq5 – Trend Lines, Supports and Resistances für MetaTrader 5
//+------------------------------------------------------------------+
// Nachbau des TradingView-Indikators "Trend Lines, Supports and Resistances" (Pine Script v5) von ismailcarlik.
// Pivots, Trendlinien, Support- und Resistance-Zonen und ihre Einstellungen rechnen wie im Original (gegen TradingView geprüft).
//
// Nicht im Original, hier dazugekommen:
//   BUY und SELL, Stop-Loss und Ziel, Positions-Boxen, Dashboard, Backtest-Tabelle, Kerzen-Countdown, Knopfleiste.
// NEU IN V2 (alles ab Werk aus, dann sind die Signale gleich wie in V1):
//   Signale: Abprall, Fehlausbruch, Bruch mit Retest. Nur Long oder nur Short.
//   Filter: höhere Zeitebene, ADX, EMA, Volumen, Mindestzahl an Berührungen.
//   Stop hinter der Zone, Ziel an der nächsten Zone oder drei Teilziele TP1 bis TP3.
//   Dazu: Trend weiterer Zeitebenen im Dashboard.
//
// WICHTIG: Ein Pivot steht erst fest, wenn "Pivot Länge" Kerzen danach geschlossen sind (ab Werk 20). Die Linien und Zonen im
//   Chart zeigen wie im Original nur den Stand von jetzt. Gebrochene verschwinden, neue kommen dazu.
//   BUY und SELL nicht: Sie rechnen nur mit dem, was damals schon bekannt war, stehen bei Kerzenschluss fest und bleiben.
//
// SIGNALE: Trendlinien-Bruch und S/R-Bruch. Die Kerze davor schließt noch auf der alten Seite, die Signalkerze dahinter.
//   Einstieg ist die Eröffnung der nächsten Kerze. Immer nur ein Trade gleichzeitig. Trifft eine Kerze Stop und Ziel, zählt der
//   Stop. Springt der Kurs über den Stop, zählt die Eröffnung. 1 R ist der Abstand vom Einstieg zum Stop.
//
// BUFFER FÜR EAs (iCustom + CopyBuffer, Signale ab Kerze 1 lesen):
//   2 nächster Support  3 nächste Resistance (EMPTY_VALUE = keine)  4 Trendlinien (1 = nur aufwärts, -1 = nur abwärts, 0 = beides oder keine)
//   5 Long-Signal  6 Short-Signal (1 oder 0)  7 Stop-Loss-Preis zum Signal  8 ATR 14
//   9 Signalart als Summe: 1 Trendlinien-Bruch, 2 S/R-Bruch, 4 Abprall, 8 Fehlausbruch, 16 Retest  10 Signal ohne Filter (1, -1 oder 0)
//   11 Trend der höheren Zeitebene (EMPTY_VALUE = Verlauf fehlt noch)  12 nächste Zone als Ziel (EMPTY_VALUE = keine)
//
// Lizenz: Mozilla Public License 2.0 (https://mozilla.org/MPL/2.0/)
// © ismailcarlik (Original) – MT5-Fassung: VrilyaSS, Dezember 2026
//+------------------------------------------------------------------+
#property copyright   "Original (TradingView): ismailcarlik – MT5-Fassung: VrilyaSS"
#property link        "https://github.com/VrilyaSSLuxion/Trendlines-Support-Resistance-MT5"
#property version     "2.00"
#property description "Trendlinien, Support und Resistance V2 mit BUY- und SELL-Signalen"
#property description "Mit Positions-Boxen, Dashboard, Backtest-Tabelle und Kerzen-Countdown"
#property description "Keine Anlageberatung. Lizenz: MPL 2.0"
#property indicator_chart_window
#property indicator_buffers 13
#property indicator_plots   2
#property indicator_label1  "Pivot Hoch"
#property indicator_type1   DRAW_ARROW
#property indicator_label2  "Pivot Tief"
#property indicator_type2   DRAW_ARROW

enum ENUM_TSR_EXT
  {
   EX_KEINE = 0,        // Keine (None)
   EX_LINKS,            // Links (Left)
   EX_RECHTS,           // Rechts (Right)
   EX_BEIDE             // Beide (Both)
  };
enum ENUM_TSR_EXIT
  {
   AX_ZIEL = 0,         // Festes Ziel (RR)
   AX_GEGEN,            // Gegensignal
   AX_ZONE,             // Nächste Zone (sonst festes Ziel)
   AX_TP3               // Drei Teilziele TP1, TP2, TP3
  };
enum ENUM_TSR_SL
  {
   TL_SWING = 0,        // Swing-Hoch/Tief
   TL_ATR,              // ATR
   TL_KERZE,            // Hoch/Tief der Signalkerze
   TL_ZONE              // Hinter der Zone oder Linie
  };
enum ENUM_TSR_RI
  {
   RI_BEIDE = 0,        // Long und Short
   RI_LONG,             // Nur Long
   RI_SHORT             // Nur Short
  };
enum ENUM_TSR_FREQ
  {
   FR_SOFORT = 0,       // Sofort, einmal je Kerze
   FR_SCHLUSS           // Bei Kerzenschluss
  };
enum ENUM_TSR_KLICK
  {
   KL_EINE = 0,         // Ja, immer nur eine Box offen
   KL_MEHR,             // Ja, mehrere Boxen gleichzeitig
   KL_AUS               // Nein
  };
enum ENUM_TA_BOX
  {
   BOX_HAKEN = 0,       // Nur aktueller Trade, alte mit Haken oder X
   BOX_AKTUELL,         // Nur aktueller Trade
   BOX_KURZ,            // Alle Trades, alte Boxen schmal
   BOX_STRICHE,         // Striche statt Boxen
   BOX_LABELS,          // Keine Boxen, nur BUY / SELL
   BOX_ALLE             // Alle Boxen in voller Länge
  };
enum ENUM_TA_TEXT
  {
   BTX_MITTE = 0,       // In der Mitte der Box
   BTX_RECHTS,          // Rechts neben der Box
   BTX_AUS              // Aus
  };
enum ENUM_TA_POS
  {
   POS_OL = 0,          // oben links
   POS_OM,              // oben Mitte
   POS_OR,              // oben rechts
   POS_UL,              // unten links
   POS_UM,              // unten Mitte
   POS_UR               // unten rechts
  };

input bool             InpOnlyCalc  = false;         // Nur rechnen, nichts zeichnen (für EAs)
input group "Pivots (wie im Original)"
input int              InpLen       = 20;            // Pivot Länge
input bool             InpMark      = false;         // Pivots markieren
input group "Trendlinien (wie im Original)"
input bool             InpTl        = true;          // Trendlinien an
input int              InpTlPt      = 3;             // So viele letzte Pivots prüfen
input int              InpTlMax     = 0;             // Erlaubte Verletzungen (Kerzen)
input int              InpTlEx      = 3;             // Letzte X Kerzen nicht mitzählen
input bool             InpTlWeg     = false;         // Gebrochene Trendlinien zeigen
input ENUM_TSR_EXT     InpTlExt     = EX_RECHTS;     // Linie verlängern
input bool             InpTlText    = true;          // Beschriftung
input group "Support und Resistance (wie im Original)"
input bool             InpSr        = true;          // Zonen an
input int              InpSrPt      = 3;             // So viele Zonen prüfen
input int              InpSrMax     = 0;             // Erlaubte Verletzungen (Kerzen)
input int              InpSrEx      = 3;             // Letzte X Kerzen nicht mitzählen
input bool             InpSrText    = true;          // Beschriftung
input group "Farben (wie im Original)"
input color            InpColH      = C'41,98,255';  // Support und Aufwärtslinien
input color            InpColL      = C'255,82,82';  // Resistance und Abwärtslinien
input int              InpDick      = 1;             // Liniendicke
input group "Signale"
input bool             InpSTl       = true;          // Trendlinien-Bruch
input bool             InpSSr       = true;          // Support/Resistance-Bruch
input bool             InpSAb       = false;         // Abprall an Zone oder Trendlinie
input bool             InpSFa       = false;         // Fehlausbruch an der Zone
input bool             InpSRe       = false;         // Bruch mit Retest der Zone
input int              InpReBars    = 30;            // Retest: höchstens X Kerzen nach dem Bruch
input ENUM_TSR_RI      InpRichtung  = RI_BEIDE;      // Richtung
input group "Ausstieg und Stop-Loss"
input ENUM_TSR_EXIT    InpExit      = AX_ZIEL;       // Ausstieg
input double           InpRR        = 2.0;           // Festes Ziel in R
input ENUM_TSR_SL      InpSlArt     = TL_SWING;      // Stop-Loss Art
input int              InpSlSwing   = 10;            // Swing: Anzahl Kerzen (mit Signalkerze)
input double           InpSlPuffer  = 0.25;          // Puffer hinter dem Stop (x ATR 14, nicht bei Art ATR)
input double           InpSlMin     = 0.75;          // Stop mindestens so weit weg (x ATR 14, nicht bei Art ATR)
input double           InpSlAtr     = 2.0;           // ATR: Abstand (x ATR 14)
input double           InpZoneMin   = 1.0;           // Nächste Zone: mindestens so weit weg (R)
input double           InpTp1       = 1.0;           // Teilziel TP1 (R)
input double           InpTp2       = 2.0;           // Teilziel TP2 (R)
input double           InpTp3       = 3.0;           // Teilziel TP3 (R)
input bool             InpTpBE      = true;          // Teilziele: nach TP1 Stop auf Einstieg
input group "Filter (ab Werk aus)"
input bool             InpF1        = false;         // Filter 1: höhere Zeitebene muss zustimmen (Kurs über/unter EMA 50)
input ENUM_TIMEFRAMES  InpF1TF      = PERIOD_CURRENT;// Filter 1: Zeitebene (aktuell = automatisch)
input double           InpF2        = 0.0;           // Filter 2: ADX mindestens (0 = aus)
input int              InpF3        = 0;             // Filter 3: Kurs auf der richtigen Seite der EMA mit Länge X (0 = aus)
input double           InpF4        = 0.0;           // Filter 4: Volumen mindestens x Durchschnitt aus 20 Kerzen (0 = aus)
input int              InpF5        = 0;             // Filter 5: Zone oder Linie mindestens X-mal berührt (0 = aus)
input bool             InpWeg       = false;         // Aussortierte Signale als graues x zeigen
input group "Auswertung"
input int              InpBars      = 20000;         // So viele Kerzen auswerten
input string           InpRRListe   = "1, 1.5, 2, 3, 5"; // Backtest-Tabelle: feste Ziele in R (Komma, max. 6)
input double           InpGebuehr   = 0.0;           // Gebühr je Trade in % vom Preis (Spread zählt immer mit)
input group "Dashboard"
input bool             InpTaShow    = true;          // Dashboard anzeigen
input string           InpTaListe   = "M5, M15, H1, H4, D1"; // Trend weiterer Zeitebenen (Komma, leer = aus)
input ENUM_TA_POS      InpTaPos     = POS_UL;        // Position
input int              InpTaFont    = 8;             // Schriftgröße
input group "Backtest-Tabelle"
input bool             InpBtShow    = true;          // Backtest-Tabelle anzeigen
input ENUM_TA_POS      InpBtPos     = POS_OL;        // Position
input int              InpBtFont    = 8;             // Schriftgröße
input group "Positions-Boxen"
input bool             InpBoxShow   = true;          // Positions-Boxen und BUY/SELL anzeigen
input ENUM_TA_BOX      InpBoxArt    = BOX_HAKEN;     // Darstellung
input ENUM_TA_TEXT     InpBoxText   = BTX_MITTE;     // Aktuelle Box: Entry, SL und Ziel beschriften
input int              InpBoxAkt    = 5;             // Aktuelle Box: X Kerzen nach rechts verlängern
input int              InpBoxBreit  = 3;             // Alte Boxen und Striche: X Kerzen breit
input int              InpBoxMax    = 100;           // Anzahl gezeichneter Signale (die letzten)
input bool             InpUrspr     = true;          // Gebrochene Linie oder Zone zur Box zeigen
input color            InpColTP     = C'8,153,129';  // Farbe Gewinn-Bereich
input color            InpColSL     = C'242,54,69';  // Farbe Verlust-Bereich
input int              InpTransp    = 75;            // Transparenz der Boxen (0-100 %)
input group "Knöpfe im Chart"
input bool             InpMenue     = true;          // Knopfleiste zum Ein- und Ausblenden anzeigen
input ENUM_TA_POS      InpMnPos     = POS_UR;        // Platz der Knopfleiste
input ENUM_TSR_KLICK   InpKlick     = KL_EINE;       // Klick auf ein Signal öffnet seine Box
input group "Kerzen-Countdown"
input bool             InpCdShow    = true;          // Countdown anzeigen
input string           InpCdListe   = "M1, M5, M15, H1"; // Weitere Zeitebenen (Komma, leer = nur Chart)
input int              InpCdFont    = 8;             // Schriftgröße
input int              InpCdX       = 30;            // Abstand rechts neben der Kerze (Pixel)
input bool             InpCdShift   = true;          // Rechten Chartrand einschalten (Platz für den Countdown)
input int              InpCdRot     = 10;            // Rot ab X Sekunden vor Kerzenschluss (0 = aus)
input int              InpCdOrange  = 5;             // Orange in den letzten X Sekunden (0 = aus)
input int              InpCdGruen   = 5;             // Grün in den ersten X Sekunden (0 = aus)
input group "Alarme – wie melden?"
input bool             InpAlPopup   = false;         // Fenster in MT5
input bool             InpAlPush    = false;         // Push aufs Handy
input bool             InpAlMail    = false;         // E-Mail
input bool             InpAlTon     = false;         // Ton
input group "Alarme – welche?"
input bool             InpAlSig     = true;          // BUY und SELL (bei Kerzenschluss)
input bool             InpAlAus     = true;          // Auch Ausstiege melden
input bool             InpAlPiv     = false;         // Neuer Pivot (wie im Original)
input bool             InpAlTl      = false;         // Trendlinie berührt oder gebrochen (wie im Original)
input bool             InpAlSr      = false;         // Support oder Resistance berührt oder gebrochen (wie im Original)
input ENUM_TSR_FREQ    InpAlFreq    = FR_SOFORT;     // Linien und Zonen: wann melden

double NaN = 0.0;              // wie "na" in Pine: jeder Vergleich damit ist falsch
int    g_vor = 400;            // Vorlauf: so viele Kerzen vor dem ersten Signal
#define ART_N 5
#define KN_DASH 1
#define KN_BT   2
#define KN_SIG  4
#define KN_BOX  8
#define KN_TM   16
#define KN_LIN  32
#define KN_ALLES 64

//+------------------------------------------------------------------+
//| Kurse mit ATR, ADX und EMA                                       |
//+------------------------------------------------------------------+
class CReihe
  {
public:
   string            sym;
   ENUM_TIMEFRAMES   tf;
   int               n, len;                             // len = Länge der EMA (0 = keine)
   MqlRates          r[];
   double            tr[], atr[], dp[], dm[], pl[], mi[], dx[], adx[], ema[];

   void              Init(const string s, const ENUM_TIMEFRAMES t, const int l) { sym = s; tf = t; len = l; n = 0; }
   void              Size(const int m);
   void              Calc(const int k);
   bool              Load(const int anzahl, const datetime ab);
   int               Fertig(const datetime bis);           // letzte Kerze, die bis dahin geschlossen war
   int               Trend(const int k) { return(r[k].close > ema[k] ? 1 : r[k].close < ema[k] ? -1 : 0); }
private:
   double            Rma(const double &a[], const double &q[], const int k, const int l, const int ab);
  };

void CReihe::Size(const int m)
  {
   const int res = 1000;
   ArrayResize(tr, m, res); ArrayResize(atr, m, res); ArrayResize(dp, m, res); ArrayResize(dm, m, res); ArrayResize(pl, m, res);
   ArrayResize(mi, m, res); ArrayResize(dx, m, res); ArrayResize(adx, m, res); ArrayResize(ema, m, res);
  }

// Wilder-Glättung wie rma() in Pine, Startwert ist der einfache Durchschnitt. ab = erste gültige Kerze von q
double CReihe::Rma(const double &a[], const double &q[], const int k, const int l, const int ab)
  {
   const int s = ab + l - 1;
   if(k < s)
      return(NaN);
   if(k > s)
      return((a[k - 1] * (l - 1) + q[k]) / l);
   double z = 0;
   for(int j = ab; j <= s; j++)
      z += q[j];
   return(z / l);
  }

void CReihe::Calc(const int k)
  {
   const double h = r[k].high, l = r[k].low, c = r[k].close, c1 = (k > 0) ? r[k - 1].close : c;
   tr[k] = (k > 0) ? MathMax(h, c1) - MathMin(l, c1) : h - l;
   atr[k] = Rma(atr, tr, k, 14, 1);
   const double du = (k > 0) ? h - r[k - 1].high : 0, dd = (k > 0) ? r[k - 1].low - l : 0;
   dp[k] = (du > dd && du > 0) ? du : 0;
   dm[k] = (dd > du && dd > 0) ? dd : 0;
   pl[k] = Rma(pl, dp, k, 14, 1);
   mi[k] = Rma(mi, dm, k, 14, 1);
   dx[k] = (k < 14 || pl[k] + mi[k] == 0) ? 0 : 100 * MathAbs(pl[k] - mi[k]) / (pl[k] + mi[k]);
   adx[k] = Rma(adx, dx, k, 14, 14);
   ema[k] = (len < 1 || k == 0) ? c : ema[k - 1] + (c - ema[k - 1]) * 2.0 / (len + 1);
  }

// Kurse selbst laden (andere Symbole und Zeitebenen). ab > 0: Verlauf muss bis dahin zurückreichen
bool CReihe::Load(const int anzahl, const datetime ab)
  {
   MqlRates neu[];
   int von = 0;
   if(n > 0)
     {
      const int m = CopyRates(sym, tf, 0, 10, neu);
      if(m <= 0)
         return(false);
      int j = 0;
      while(j < m && neu[j].time != r[n - 1].time)
         j++;
      if(j < m)                                          // anschließen: letzte Kerze erneuern, neue anhängen
        {
         von = n - 1;
         n = von + m - j;
         ArrayResize(r, n, 1000);
         for(int i = 0; i < m - j; i++)
            r[von + i] = neu[j + i];
         Size(n);
         for(int k = von; k < n; k++)
            Calc(k);
         return(true);
        }
     }
   int want = anzahl;
   if(ab > 0)
     {
      const int da = Bars(sym, tf, ab, D'2100.01.01');
      if(da <= 0)
         return(false);                                  // Verlauf wird noch geladen
      want = MathMax(want, da + g_vor);
     }
   const int m = CopyRates(sym, tf, 0, want, neu);
   if(m <= 0 || (!SeriesInfoInteger(sym, tf, SERIES_SYNCHRONIZED) && !MQLInfoInteger(MQL_TESTER)))
      return(false);
   n = m;
   ArrayResize(r, n, 1000);
   for(int i = 0; i < n; i++)
      r[i] = neu[i];
   Size(n);
   for(int k = 0; k < n; k++)
      Calc(k);
   return(true);
  }

int CReihe::Fertig(const datetime bis)
  {
   const int ps = PeriodSeconds(tf);
   int a = 0, b = n - 1, z = -1;
   while(a <= b)
     {
      const int m = (a + b) / 2;
      if(r[m].time + ps <= bis) { z = m; a = m + 1; }
      else b = m - 1;
     }
   return(z);
  }
//+------------------------------------------------------------------+
//| Globale Werte                                                    |
//+------------------------------------------------------------------+
double B0[], B1[], B2[], B3[], B4[], B5[], B6[], B7[], B8[], B9[], B10[];
double B11[], B12[];
CReihe   g_htf;                // höhere Zeitebene für Filter 1
ENUM_TIMEFRAMES g_htfTF = PERIOD_H4;
CReihe   g_liste[8];
int      g_listeN = 0;
bool     g_warten = false;     // Verlauf der höheren Zeitebene fehlt noch
bool     g_nachholen = false;
CReihe   g_o;                  // Chart
int      g_off = 0;            // Kerze k hier = Kerze k+g_off im Chart
int      g_kern = -1;          // letzte geschlossene Kerze, die der Rechenkern gesehen hat
int      g_done = -1;          // letzte ausgewertete geschlossene Kerze
bool     g_draw = false;
bool     g_neu = true;         // Boxen und Tabellen neu zeichnen
string   g_pre = "";
string   g_kurz = "TSR V2";
int      g_klein = 0;          // minimierte Tabellen und ausgeblendete Teile (KN_...)
datetime g_alarm = 0;
string   g_taAlt = "";
bool     Aus(const int bit) { return((g_klein & (KN_ALLES | bit)) != 0); }

struct SLin                                              // Trendlinie (art 0) oder Zone (art 1)
  {
   int               art, seite;                         // seite -1 = unter dem Kurs (Aufwärtslinie, Support), 1 = darüber
   int               x1, x2, viol, bis;                  // viol = Verletzungen bis zur Kerze bis
   double            y1, m, dick;                        // Preis bei x1, Steigung je Kerze, Höhe der Zone
   bool              ok;
   double            Preis(const int k) const { return(y1 + m * (k - x1)); }
  };
int      g_hp[], g_lp[];       // bestätigte Pivots (Kerzen, alt nach neu)
SLin     g_lin[];              // Linien und Zonen zur letzten geschlossenen Kerze
SLin     g_akt[];              // dieselben mit der laufenden Kerze, für die Anzeige
struct SBruch { SLin l; int k; };
SBruch   g_br[];               // gebrochene Zonen, die auf einen Retest warten
struct SRoh { int k, dir, art, tests; double sl, ziel; SLin l; };
SRoh     g_roh[];              // alle Signale vor den Filtern

struct STrade
  {
   int               sig, bar, exitBar, dir, res;        // Signalkerze, Einstieg, Ausstieg (-1 = offen), Richtung, 1/-1
   int               grund, art;                         // 1 Stop, 2 Ziel, 3 Gegensignal
   double            entry, sl, tp, stop, aus, r, rest, kost;  // stop = aktueller Stop, r = Ergebnis bisher, rest = offener Anteil
   SLin              l;
  };
STrade   g_tr[];
struct SSig { int k, dir, tr, art; };                    // alle Signale, tr = Nummer des Trades oder -1
SSig     g_sg[];
struct SStat { bool in; int art, dir, n, win, stufe; double rr, entry, sl, stop, tp, risk, kost, r, rest, brutto, netto; };
SStat    g_stat[];             // 0 = Einstellung der Boxen, danach die Zeilen der Tabelle
int      g_auf[];              // per Klick geöffnete Boxen (Nummern der Trades)

ENUM_TIMEFRAMES TfVon(string s)
  {
   StringTrimLeft(s);
   StringTrimRight(s);
   StringToUpper(s);
   const ENUM_TIMEFRAMES a[] = {PERIOD_M1, PERIOD_M2, PERIOD_M3, PERIOD_M4, PERIOD_M5, PERIOD_M6, PERIOD_M10, PERIOD_M12, PERIOD_M15, PERIOD_M20, PERIOD_M30,
                                PERIOD_H1, PERIOD_H2, PERIOD_H3, PERIOD_H4, PERIOD_H6, PERIOD_H8, PERIOD_H12, PERIOD_D1, PERIOD_W1
                               };
   for(int i = 0; i < ArraySize(a); i++)
      if(TfName(a[i]) == s)
         return(a[i]);
   return(PERIOD_CURRENT);
  }
string TfName(const ENUM_TIMEFRAMES tf) { return(StringSubstr(EnumToString(tf == PERIOD_CURRENT ? _Period : tf), 7)); }
string   Pfeil(const int d) { return(d > 0 ? "▲" : d < 0 ? "▼" : "–"); }
int      Seite(const double a) { return(a > 0 ? 1 : a < 0 ? -1 : 0); }
string   ArtName(const int bits)
  {
   const string t[ART_N] = {"Trendlinien-Bruch", "S/R-Bruch", "Abprall", "Fehlausbruch", "Retest"};
   string s = "";
   for(int i = 0; i < ART_N; i++)
      if((bits & (1 << i)) != 0)
         s += (s == "" ? "" : " + ") + t[i];
   return(s);
  }

//+------------------------------------------------------------------+
//| Start und Ende                                                   |
//+------------------------------------------------------------------+
void StatNeu(const int art, const double rr)
  {
   const int j = ArraySize(g_stat);
   ArrayResize(g_stat, j + 1);
   ZeroMemory(g_stat[j]);
   g_stat[j].art = art;
   g_stat[j].rr = rr;
  }

int OnInit()
  {
   NaN = MathArcsin(2.0);
   if(InpLen < 1 || InpTlPt < 2 || InpSrPt < 1 || InpTlMax < 0 || InpSrMax < 0 || InpTlEx < 0 || InpSrEx < 0 || InpRR <= 0 || InpSlAtr <= 0 || InpSlSwing < 1 || InpSlPuffer < 0 || InpSlMin < 0 || InpBars < 1)
     {
      Print(g_kurz, ": Pivot Länge, Anzahl Pivots, Verletzungen, Ziel, Stop und Kerzenzahl bitte prüfen.");
      return(INIT_PARAMETERS_INCORRECT);
     }
   g_vor = MathMax(400, 10 * InpLen);
   int ema = 0;
   if(InpTp1 <= 0 || InpTp2 <= InpTp1 || InpTp3 <= InpTp2 || InpF3 < 0 || InpReBars < 1 || InpZoneMin < 0)
     {
      Print(g_kurz, ": Es muss gelten TP1 < TP2 < TP3. EMA-Länge, Retest-Kerzen und Zonen-Abstand dürfen nicht negativ sein.");
      return(INIT_PARAMETERS_INCORRECT);
     }
   g_vor = MathMax(g_vor, 4 * InpF3 + 50);
   ema = InpF3;
   SetIndexBuffer(0, B0, INDICATOR_DATA);           SetIndexBuffer(1, B1, INDICATOR_DATA);
   SetIndexBuffer(2, B2, INDICATOR_CALCULATIONS);   SetIndexBuffer(3, B3, INDICATOR_CALCULATIONS);   SetIndexBuffer(4, B4, INDICATOR_CALCULATIONS);
   SetIndexBuffer(5, B5, INDICATOR_CALCULATIONS);   SetIndexBuffer(6, B6, INDICATOR_CALCULATIONS);   SetIndexBuffer(7, B7, INDICATOR_CALCULATIONS);
   SetIndexBuffer(8, B8, INDICATOR_CALCULATIONS);   SetIndexBuffer(9, B9, INDICATOR_CALCULATIONS);   SetIndexBuffer(10, B10, INDICATOR_CALCULATIONS);
   SetIndexBuffer(11, B11, INDICATOR_CALCULATIONS); SetIndexBuffer(12, B12, INDICATOR_CALCULATIONS);
   for(int p = 0; p < 2; p++)
     {
      PlotIndexSetDouble(p, PLOT_EMPTY_VALUE, EMPTY_VALUE);
      PlotIndexSetInteger(p, PLOT_DRAW_TYPE, InpMark ? DRAW_ARROW : DRAW_NONE);
      PlotIndexSetInteger(p, PLOT_ARROW, p == 0 ? 217 : 218);
      PlotIndexSetInteger(p, PLOT_ARROW_SHIFT, p == 0 ? -10 : 10);
      PlotIndexSetInteger(p, PLOT_LINE_COLOR, p == 0 ? InpColH : InpColL);
      PlotIndexSetInteger(p, PLOT_LINE_WIDTH, 2);
     }
   IndicatorSetString(INDICATOR_SHORTNAME, g_kurz);
   IndicatorSetInteger(INDICATOR_DIGITS, _Digits);

   g_o.Init(_Symbol, _Period, ema);
   g_htfTF = (InpF1TF != PERIOD_CURRENT) ? InpF1TF : HoehereTF();
   if(InpF1 && PeriodSeconds(g_htfTF) <= PeriodSeconds(_Period))
     {
      Print(g_kurz, ": Die Zeitebene von Filter 1 muss höher sein als die des Charts.");
      return(INIT_PARAMETERS_INCORRECT);
     }
   g_htf.Init(_Symbol, g_htfTF, 50);
   g_listeN = 0;
   string tl[];
   const int tn = StringSplit(InpTaListe, ',', tl);
   for(int i = 0; i < tn && g_listeN < 8; i++)
     {
      const ENUM_TIMEFRAMES t = TfVon(tl[i]);
      if(t != PERIOD_CURRENT)
         g_liste[g_listeN++].Init(_Symbol, t, 50);
     }
   ArrayResize(g_stat, 0);
   StatNeu(InpExit, InpRR);
   StatNeu(AX_GEGEN, 0);
   StatNeu(AX_ZONE, InpRR);
   StatNeu(AX_TP3, 0);
   const int fest = ArraySize(g_stat);
   string x[];
   const int m = StringSplit(InpRRListe, ',', x);
   for(int i = 0; i < m && ArraySize(g_stat) < fest + 6; i++)
      if(StringToDouble(x[i]) > 0)
         StatNeu(AX_ZIEL, StringToDouble(x[i]));
   g_draw = !InpOnlyCalc && !(MQLInfoInteger(MQL_TESTER) && !MQLInfoInteger(MQL_VISUAL_MODE));
   g_pre = "TSR2_" + IntegerToString((long)GetTickCount64()) + "_" + IntegerToString(MathRand()) + "_";
   g_done = -1;
   g_neu = true;
   g_taAlt = "";
   ArrayResize(g_auf, 0);
   if(g_draw)
     {
      const string gv = "TSR2." + IntegerToString(ChartID());
      g_klein = GlobalVariableCheck(gv) ? (int)GlobalVariableGet(gv) : 0;
      if(!InpMenue)
         g_klein &= (KN_DASH | KN_BT);                   // ohne Knopfleiste darf nichts ausgeblendet bleiben
      if(InpCdShow && InpCdShift)
        {
         ChartSetInteger(0, CHART_SHIFT, true);
         if(ChartGetDouble(0, CHART_SHIFT_SIZE) < 20)
            ChartSetDouble(0, CHART_SHIFT_SIZE, 20);
        }
     }
   if(!MQLInfoInteger(MQL_TESTER) || g_draw)
      EventSetMillisecondTimer(500);
   return(INIT_SUCCEEDED);
  }

ENUM_TIMEFRAMES HoehereTF()
  {
   const int s = PeriodSeconds(_Period);
   if(s < 300)    return(PERIOD_M15);
   if(s < 900)    return(PERIOD_M30);
   if(s < 1800)   return(PERIOD_H1);
   if(s < 14400)  return(PERIOD_H4);
   if(s < 86400)  return(PERIOD_D1);
   if(s < 604800) return(PERIOD_W1);
   return(PERIOD_MN1);
  }
int HtfMin() { return(200); }                             // so viel Vorlauf braucht die EMA 50

void OnDeinit(const int reason)
  {
   EventKillTimer();
   if(!g_draw)
      return;
   ObjectsDeleteAll(0, g_pre);
   for(int i = 0; i < ArraySize(g_res); i++)
      ResourceFree(g_res[i]);
   ArrayResize(g_res, 0);
   if(reason == REASON_REMOVE)
      GlobalVariableDel("TSR2." + IntegerToString(ChartID()));
   ChartRedraw();
  }

//+------------------------------------------------------------------+
//| Rechenkern: Pivots, Trendlinien, Zonen                           |
//+------------------------------------------------------------------+
double Rand(const int k, const int seite) { return(seite > 0 ? g_o.r[k].high : g_o.r[k].low); }

// Wie ta.pivothigh / ta.pivotlow: links darf ein gleich hoher Wert stehen, rechts nicht (gegen TradingView geprüft)
bool Pivot(const int p, const int seite)
  {
   if(p < InpLen)
      return(false);
   const double v = Rand(p, seite) * seite;
   for(int j = 1; j <= InpLen; j++)
      if(Rand(p - j, seite) * seite > v || Rand(p + j, seite) * seite >= v)
         return(false);
   return(true);
  }

void Dazu(SLin &a[], const int art, const int seite, const int x1, const int x2)
  {
   const int n = ArraySize(a);
   ArrayResize(a, n + 1, 16);
   SLin l;
   l.art = art;
   l.seite = seite;
   l.x1 = x1;
   l.x2 = x2;
   l.y1 = Rand(x1, seite);
   l.m = (art == 0) ? (Rand(x2, seite) - l.y1) / (x2 - x1) : 0;
   l.dick = (art == 0) ? 0 : (seite > 0) ? l.y1 - MathMax(g_o.r[x1].open, g_o.r[x1].close) : MathMin(g_o.r[x1].open, g_o.r[x1].close) - l.y1;
   l.viol = 0;
   l.bis = x1;
   l.ok = true;
   a[n] = l;
  }

void Bauen(SLin &a[], const int &p[], const int seite)
  {
   const int n = ArraySize(p);
   if(InpTl)
      for(int i = MathMax(0, n - InpTlPt); i < n; i++)
         for(int j = i + 1; j < n; j++)
            if((Rand(p[j], seite) - Rand(p[i], seite)) * seite < 0)    // Aufwärtslinie: das zweite Tief liegt höher
               Dazu(a, 0, seite, p[i], p[j]);
   if(InpSr)
      for(int i = n - 1, z = 0; i > 0 && z < InpSrPt; i--)
         if((Rand(p[i], seite) - Rand(p[i - 1], seite)) * seite > 0)   // Support: tiefer als das Pivot-Tief davor
           {
            Dazu(a, 1, seite, p[i], p[i]);
            z++;
           }
  }

void Zaehlen(SLin &l, const int bis)                      // Kerzen, die über die Linie hinaus waren
  {
   while(l.bis < bis)
     {
      l.bis++;
      if((Rand(l.bis, l.seite) - l.Preis(l.bis)) * l.seite > 1e-9)
         l.viol++;
     }
   l.ok = (l.viol <= (l.art == 0 ? InpTlMax : InpSrMax));
  }
int Ausnahme(const SLin &l) { return(l.art == 0 ? InpTlEx : InpSrEx); }

int Beruehrt(const SLin &l, const int bis)                // wie oft kam der Kurs an die Linie (mit mindestens 5 Kerzen Abstand)
  {
   int z = 0, alt = -100;
   for(int k = l.x1; k <= bis; k++)
      if(k - alt >= 5 && (l.Preis(k) - Rand(k, l.seite)) * l.seite <= 0.25 * g_o.atr[k])
        {
         z++;
         alt = k;
        }
   return(z);
  }

double StopPreis(const int k, const int dir, const SLin &l)
  {
   const double a = g_o.atr[k], c = g_o.r[k].close;
   if(InpSlArt == TL_ATR)
      return(c - dir * InpSlAtr * a);
   double x = Rand(k, -dir);
   if(InpSlArt == TL_SWING)
      for(int j = MathMax(0, k - InpSlSwing + 1); j < k; j++)
         x = (dir > 0) ? MathMin(x, g_o.r[j].low) : MathMax(x, g_o.r[j].high);
   if(InpSlArt == TL_ZONE)
      x = l.Preis(k) - (l.seite == dir ? dir * l.dick : 0);              // hinter der ganzen Zone
   x -= dir * InpSlPuffer * a;
   return((c - x) * dir < InpSlMin * a ? c - dir * InpSlMin * a : x);
  }

void Treffer(SRoh &s, const int art, const int k, const SLin &l)
  {
   s.art |= art;
   int t = 0;
   if(InpF5 > 0)
      t = Beruehrt(l, k - 1);
   if(s.k < 0 || t >= s.tests)
     {
      s.tests = t;
      s.l = l;
     }
   s.k = k;
  }

// Eine geschlossene Kerze auswerten. Benutzt nur, was bei ihrem Schluss bekannt war
void Kern(const int k)
  {
   const int i = k + g_off, p = k - InpLen;
   const double c = g_o.r[k].close, a = g_o.atr[k], kc = c - g_o.r[k].open;
   bool neu = false;
   for(int s = -1; s <= 1; s += 2)
      if(Pivot(p, s))
        {
         neu = true;
         if(s > 0) { const int n = ArraySize(g_hp); ArrayResize(g_hp, n + 1, 500); g_hp[n] = p; B0[p + g_off] = g_o.r[p].high; }
         else      { const int n = ArraySize(g_lp); ArrayResize(g_lp, n + 1, 500); g_lp[n] = p; B1[p + g_off] = g_o.r[p].low; }
        }
   if(neu)
     {
      ArrayResize(g_lin, 0, 16);
      Bauen(g_lin, g_lp, -1);
      Bauen(g_lin, g_hp, 1);
     }
   SRoh lo, sh;
   ZeroMemory(lo);
   ZeroMemory(sh);
   lo.k = sh.k = -1;
   int auf = 0, ab = 0;
   for(int j = ArraySize(g_br) - 1; j >= 0; j--)          // gebrochene Zonen: kommt der Kurs zurück und prallt ab?
     {
      const SBruch b = g_br[j];
      const int q = -b.l.seite;
      const double g = b.l.y1;
      bool weg = (k - b.k > InpReBars || (c - g) * q > b.l.dick);
      if(!weg && (Rand(k, q) - g) * q >= -0.1 * a && (c - g) * q < 0 && kc * q < 0)
        {
         if(q > 0) Treffer(sh, 16, k, b.l);
         else      Treffer(lo, 16, k, b.l);
         weg = true;
        }
      if(weg)
         ArrayRemove(g_br, j, 1);
     }
   for(int j = 0; j < ArraySize(g_lin); j++)
     {
      Zaehlen(g_lin[j], k - MathMax(1, Ausnahme(g_lin[j])));
      const SLin l = g_lin[j];
      if(!l.ok)
         continue;
      const int q = -l.seite;                             // q = 1: Linie unter dem Kurs, -1: darüber (alles gespiegelt)
      const double g = l.Preis(k), e = (Rand(k, l.seite) - g) * q, d = (c - g) * q;
      if(l.art == 0 && d >= 0) { if(q > 0) auf++; else ab++; }
      if(l.art == 1 && d > 0)
        {
         if(q > 0) B2[i] = (B2[i] == EMPTY_VALUE) ? g : MathMax(B2[i], g);
         else      B3[i] = (B3[i] == EMPTY_VALUE) ? g : MathMin(B3[i], g);
        }
      if((g_o.r[k - 1].close - l.Preis(k - 1)) * q >= 0 && d < 0)
        {
         if(l.art == 0 ? InpSTl : InpSSr)
           {
            if(q > 0) Treffer(sh, l.art == 0 ? 1 : 2, k, l);
            else      Treffer(lo, l.art == 0 ? 1 : 2, k, l);
           }
         if(InpSRe && l.art == 1)
           {
            const int n = ArraySize(g_br);
            ArrayResize(g_br, n + 1, 16);
            g_br[n].l = l;
            g_br[n].k = k;
           }
        }
      if(InpSAb && e >= 0 && e <= MathMax(l.dick, 0.15 * a) && d > l.dick && kc * q > 0)
        {
         if(q > 0) Treffer(lo, 4, k, l);
         else      Treffer(sh, 4, k, l);
        }
      if(InpSFa && l.art == 1 && e < 0 && d > 0 && kc * q > 0)
        {
         if(q > 0) Treffer(lo, 8, k, l);
         else      Treffer(sh, 8, k, l);
        }
     }
   B4[i] = (auf > 0 && ab == 0) ? 1 : (ab > 0 && auf == 0) ? -1 : 0;
   if(k < g_vor || (lo.k < 0) == (sh.k < 0))              // kein Signal oder beide Richtungen zugleich
      return;
   SRoh s = (lo.k >= 0) ? lo : sh;
   s.dir = (lo.k >= 0) ? 1 : -1;
   s.sl = NormalizeDouble(StopPreis(k, s.dir, s.l), _Digits);
   s.ziel = 0;
   for(int j = 0; j < ArraySize(g_lin); j++)              // nächste Zone in Richtung des Trades
      if(g_lin[j].ok && g_lin[j].art == 1 && g_lin[j].seite == s.dir)
        {
         const double z = g_lin[j].y1 - s.dir * g_lin[j].dick;
         if((z - c) * s.dir >= MathMax(_Point, InpZoneMin * MathAbs(c - s.sl)) && (s.ziel == 0 || (s.ziel - z) * s.dir > 0))
            s.ziel = z;
        }
   const int n = ArraySize(g_roh);
   ArrayResize(g_roh, n + 1, 500);
   g_roh[n] = s;
  }

void Leer(const int i, const int k)
  {
   B0[i] = B1[i] = B2[i] = B3[i] = B7[i] = EMPTY_VALUE;
   B4[i] = B5[i] = B6[i] = B9[i] = B10[i] = 0;
   B8[i] = MathIsValidNumber(g_o.atr[k]) ? g_o.atr[k] : EMPTY_VALUE;
   B11[i] = 0;
   B12[i] = EMPTY_VALUE;
  }

int RohZu(const int k)                                    // Rohsignal der Kerze k oder -1
  {
   int a = 0, b = ArraySize(g_roh) - 1;
   while(a <= b)
     {
      const int m = (a + b) / 2;
      if(g_roh[m].k == k)
         return(m);
      if(g_roh[m].k < k) a = m + 1;
      else               b = m - 1;
     }
   return(-1);
  }

void Filter(const int k)                                  // Rohsignal der geschlossenen Kerze k durch die Filter schicken
  {
   const int i = k + g_off, q = RohZu(k);
   const bool da = (q >= 0);
   int s = da ? g_roh[q].dir : 0;
   B5[i] = B6[i] = 0;
   B7[i] = EMPTY_VALUE;
   B9[i] = da ? g_roh[q].art : 0;
   B10[i] = s;
   if(InpF1)
     {
      if(g_warten)
        {
         B11[i] = EMPTY_VALUE;                           // unbekannt, noch kein Signal
         return;
        }
      const int m = g_htf.Fertig(g_o.r[k].time + PeriodSeconds());
      const int hs = (m >= HtfMin()) ? g_htf.Trend(m) : 0;
      B11[i] = hs;
      if(hs * s <= 0)
         s = 0;
     }
   if(s == 0)
      return;
   if((InpRichtung == RI_LONG && s < 0) || (InpRichtung == RI_SHORT && s > 0))
      return;
   if((InpF2 > 0 && g_o.adx[k] < InpF2) || (InpF3 > 0 && (g_o.r[k].close - g_o.ema[k]) * s <= 0) || (InpF4 > 0 && VolFaktor(k) < InpF4) || (InpF5 > 0 && g_roh[q].tests < InpF5))
      return;
   B12[i] = (g_roh[q].ziel > 0) ? g_roh[q].ziel : EMPTY_VALUE;
   if(s == 0)
      return;
   B7[i] = g_roh[q].sl;
   if(s > 0) B5[i] = 1;
   else      B6[i] = 1;
  }
double VolFaktor(const int k)                             // Tick-Volumen geteilt durch den Durchschnitt der 20 Kerzen davor
  {
   double z = 0;
   for(int j = MathMax(0, k - 20); j < k; j++)
      z += (double)g_o.r[j].tick_volume;
   return(z > 0 ? 20.0 * g_o.r[k].tick_volume / z : 0);
  }

void Aktuell()                                            // Linien und Zonen mit der laufenden Kerze, wie das Original auf der letzten Kerze
  {
   const int k = g_o.n - 1, p = k - InpLen;
   int h[], l[];
   ArrayCopy(h, g_hp);
   ArrayCopy(l, g_lp);
   if(Pivot(p, 1))  { const int n = ArraySize(h); ArrayResize(h, n + 1); h[n] = p; }
   if(Pivot(p, -1)) { const int n = ArraySize(l); ArrayResize(l, n + 1); l[n] = p; }
   ArrayResize(g_akt, 0, 16);
   Bauen(g_akt, l, -1);
   Bauen(g_akt, h, 1);
   for(int j = 0; j < ArraySize(g_akt); j++)
      Zaehlen(g_akt[j], k - Ausnahme(g_akt[j]));
  }

//+------------------------------------------------------------------+
//| Gedachte Trades: Boxen (Zeile 0) und Zeilen der Tabelle          |
//+------------------------------------------------------------------+
bool FestZiel(const int art)                                 // Ausstieg mit festem Zielpreis
  {
   if(art == AX_ZONE || art == AX_TP3)
      return(true);
   return(art == AX_ZIEL);
  }

void Trades(const int k)                                 // k ist eine geschlossene Kerze, k+1 gibt es schon
  {
   const double o = g_o.r[k].open, h = g_o.r[k].high, l = g_o.r[k].low, o1 = g_o.r[k + 1].open;
   const int i = k + g_off, sig = (B5[i] > 0) ? 1 : (B6[i] > 0) ? -1 : 0, roh = (int)B10[i];
   if(sig != 0)
     {
      const int g = ArraySize(g_sg);
      ArrayResize(g_sg, g + 1, 500);
      g_sg[g].k = k;
      g_sg[g].dir = sig;
      g_sg[g].tr = -1;
      g_sg[g].art = (int)B9[i];
     }
   for(int s = 0; s < ArraySize(g_stat); s++)
     {
      SStat t = g_stat[s];
      if(t.in)
        {
         const int d = t.dir;
         int    grund = 0;
         double px = 0;
         if(d > 0 ? l <= t.stop : h >= t.stop)
           {
            grund = 1;
            px = (d > 0) ? MathMin(t.stop, o) : MathMax(t.stop, o);
           }
         else
            if(t.tp > 0 && (d > 0 ? h >= t.tp : l <= t.tp))
              {
               grund = 2;
               px = t.tp;
              }
            else
               if(t.art == AX_TP3)
                 {
                  while(t.stufe < 3)
                    {
                     const double z = TpPreis(t.entry, t.risk, d, t.stufe);
                     if(d > 0 ? h < z : l > z)
                        break;
                     t.stufe++;
                     px = z;
                     if(t.stufe < 3)
                       {
                        t.r += (z - t.entry) * d / t.risk / 3;
                        t.rest -= 1.0 / 3;
                       }
                     else
                        grund = 2;
                    }
                  if(grund == 0 && t.stufe > 0 && InpTpBE)
                     t.stop = t.entry;                   // gilt ab der nächsten Kerze
                 }
         if(grund == 0 && roh == -d && !FestZiel(t.art))
           {
            grund = 3;
            px = o1;
           }
         if(grund > 0)
           {
            t.r += t.rest * (px - t.entry) * d / t.risk;
            t.in = false;
            t.n++;
            if(t.r > 0)
               t.win++;
            t.brutto += t.r;
            t.netto  += t.r - t.kost;
           }
         if(s == 0)
           {
            const int q = ArraySize(g_tr) - 1;
            g_tr[q].stop = t.stop;
            g_tr[q].r = t.r;
            g_tr[q].rest = t.rest;
            if(grund > 0)
              {
               g_tr[q].exitBar = (grund == 3) ? k + 1 : k;
               g_tr[q].aus = px;
               g_tr[q].grund = grund;
               g_tr[q].res = (t.r > 0) ? 1 : -1;
              }
           }
        }
      const double risk = (sig == 0) ? 0 : (o1 - B7[i]) * sig;
      if(!t.in && risk >= _Point)                        // Kurslücke über den Stop hinaus: kein Trade
        {
         t.in = true;
         t.dir = sig;
         t.entry = o1;
         t.sl = t.stop = B7[i];
         t.risk = risk;
         t.tp = (t.art == AX_ZIEL) ? NormalizeDouble(o1 + sig * t.rr * risk, _Digits) : 0;
         if(t.art == AX_ZONE)
           {
            t.tp = NormalizeDouble(o1 + sig * t.rr * risk, _Digits);
            if(B12[i] != EMPTY_VALUE && (B12[i] - o1) * sig >= MathMax(_Point, 0.8 * InpZoneMin * risk))
               t.tp = NormalizeDouble(B12[i], _Digits);
           }
         t.kost = (g_o.r[k + 1].spread * _Point + o1 * InpGebuehr / 100) / risk;
         t.r = 0;
         t.rest = 1;
         t.stufe = 0;
         if(s == 0)
           {
            const int q = ArraySize(g_tr);
            ArrayResize(g_tr, q + 1, 500);
            ZeroMemory(g_tr[q]);
            g_tr[q].sig = k;
            g_tr[q].bar = k + 1;
            g_tr[q].exitBar = -1;
            g_tr[q].dir = sig;
            g_tr[q].art = (int)B9[i];
            g_tr[q].l = g_roh[RohZu(k)].l;
            g_tr[q].entry = o1;
            g_tr[q].sl = g_tr[q].stop = t.sl;
            g_tr[q].tp = t.tp;
            g_tr[q].kost = t.kost;
            g_tr[q].rest = 1;
            g_sg[ArraySize(g_sg) - 1].tr = q;
           }
        }
      g_stat[s] = t;
     }
  }
double TpPreis(const double e, const double risk, const int d, const int nr)
  {
   return(NormalizeDouble(e + d * risk * (nr == 0 ? InpTp1 : nr == 1 ? InpTp2 : InpTp3), _Digits));
  }

void TradesNull()
  {
   g_done = g_vor - 1;
   ArrayResize(g_tr, 0, 500);
   ArrayResize(g_sg, 0, 500);
   ArrayResize(g_auf, 0);
   for(int s = 0; s < ArraySize(g_stat); s++)
     {
      const int a = g_stat[s].art;
      const double rr = g_stat[s].rr;
      ZeroMemory(g_stat[s]);
      g_stat[s].art = a;
      g_stat[s].rr = rr;
     }
  }

//+------------------------------------------------------------------+
//| Berechnung                                                       |
//+------------------------------------------------------------------+
int OnCalculate(const int rates_total, const int prev_calculated, const datetime &time[], const double &open[], const double &high[],
                const double &low[], const double &close[], const long &tick_volume[], const long &volume[], const int &spread[])
  {
   if(rates_total < g_vor + 10)
      return(0);
   int von = prev_calculated - 1;
   const bool neuStart = (prev_calculated <= 0 || g_done < 0);
   if(neuStart)
     {
      g_off = MathMax(0, rates_total - InpBars - g_vor);
      TradesNull();
      g_kern = -1;
      ArrayResize(g_hp, 0, 500);
      ArrayResize(g_lp, 0, 500);
      ArrayResize(g_lin, 0, 16);
      ArrayResize(g_br, 0, 16);
      ArrayResize(g_roh, 0, 500);
      g_alarm = time[rates_total - 1];                   // beim Laden keine alten Signale melden
      ArrayInitialize(B0, EMPTY_VALUE);  ArrayInitialize(B1, EMPTY_VALUE);  ArrayInitialize(B2, EMPTY_VALUE);  ArrayInitialize(B3, EMPTY_VALUE);
      ArrayInitialize(B4, 0);  ArrayInitialize(B5, 0);  ArrayInitialize(B6, 0);  ArrayInitialize(B7, EMPTY_VALUE);
      ArrayInitialize(B8, EMPTY_VALUE);  ArrayInitialize(B9, 0);  ArrayInitialize(B10, 0);
      ArrayInitialize(B11, 0);
      ArrayInitialize(B12, EMPTY_VALUE);
      g_htf.n = 0;
      g_warten = false;
      g_nachholen = false;
      von = g_off;
      g_neu = true;
     }
   if(InpF1 && (neuStart || g_warten || rates_total != prev_calculated))
     {
      const bool vorher = g_warten;
      g_warten = !g_htf.Load(1000, time[g_off]);         // Verlauf der höheren Zeitebene fehlt noch: der Timer versucht es weiter
      if(vorher && !g_warten)
         g_nachholen = true;
     }
   const int n = rates_total - g_off;
   ArrayResize(g_o.r, n, 1000);
   g_o.Size(n);
   for(int i = MathMax(von, g_off); i < rates_total; i++)
     {
      const int k = i - g_off;
      g_o.n = k + 1;
      g_o.r[k].time = time[i];
      g_o.r[k].open = open[i];
      g_o.r[k].high = high[i];
      g_o.r[k].low = low[i];
      g_o.r[k].close = close[i];
      g_o.r[k].tick_volume = tick_volume[i];
      g_o.r[k].spread = spread[i];
      g_o.Calc(k);
      if(k > g_kern)
         Leer(i, k);
      else
         B8[i] = g_o.atr[k];
     }
   for(int k = MathMax(g_kern + 1, 15); k < n - 1; k++)   // nur geschlossene Kerzen: ein Signal kann nicht mehr verschwinden
     {
      Kern(k);
      g_kern = k;
      if(k >= g_vor)
         Filter(k);
     }
   if(!neuStart)
      LinienAlarm(n - 1, rates_total != prev_calculated);
   if(g_nachholen)
      Nachholen();
   if(g_warten)
     {
      if(g_draw && g_neu)
         Zeichnen();
      return(rates_total);
     }
   if(g_done < n - 2)
     {
      while(g_done < n - 2)
        {
         const int nt = ArraySize(g_tr);
         const bool offen = (nt > 0 && g_tr[nt - 1].exitBar < 0);
         g_done++;
         Trades(g_done);
         if(!neuStart && g_done == n - 2)
            Alarm(offen && g_tr[nt - 1].exitBar >= 0 ? nt - 1 : -1, ArraySize(g_tr) > nt ? nt : -1);
        }
      g_neu = true;
     }
   if(g_draw && g_neu)
      Zeichnen();
   return(rates_total);
  }

// Die höhere Zeitebene ist jetzt da: Signale und Trades von vorn
void Nachholen()
  {
   g_nachholen = false;
   for(int k = g_vor; k <= g_kern; k++)
      Filter(k);
   for(TradesNull(); g_done < g_o.n - 2;)
     {
      g_done++;
      Trades(g_done);
     }
   g_neu = true;
  }

string SigText(const int dir) { return(dir > 0 ? "BUY" : "SELL"); }
string RText(const double r) { return(StringFormat("%+.1f R", Null(r, 1))); }
string Grundtext(const int g) { return(g == 1 ? "Stop" : g == 2 ? "Ziel erreicht" : "Gegensignal"); }

void Senden(const string text)
  {
   const string s = g_kurz + " " + _Symbol + " " + TfName(_Period) + ": " + text;
   if(InpAlPopup) Alert(s);
   if(InpAlPush)  SendNotification(s);
   if(InpAlMail)  SendMail(g_kurz + " " + _Symbol, s);
   if(InpAlTon)   PlaySound("alert.wav");
  }

void Alarm(const int zu, const int neu)                   // Nummern der Trades oder -1
  {
   const datetime bar = g_o.r[g_o.n - 1].time;
   if(InpOnlyCalc || bar <= g_alarm)
      return;
   g_alarm = bar;
   string s = "";
   if(zu >= 0 && InpAlAus)
      s = StringFormat("%s beendet (%s), %s", SigText(g_tr[zu].dir), Grundtext(g_tr[zu].grund), RText(g_tr[zu].r));
   if(neu >= 0 && InpAlSig)
      s += (s == "" ? "" : ". Neu: ") + StringFormat("%s (%s), Entry %s, SL %s", SigText(g_tr[neu].dir), ArtName(g_tr[neu].art), Pr(g_tr[neu].entry), Pr(g_tr[neu].sl))
           + (g_tr[neu].tp > 0 ? ", TP " + Pr(g_tr[neu].tp) : "");
   if(s != "")
      Senden(s);
  }

// Die drei Alarme des Originals: neuer Pivot, Trendlinie erreicht, Zone erreicht. Je Sorte höchstens einmal je Kerze
void LinienAlarm(const int k, const bool neueKerze)
  {
   static datetime zuletzt[4];
   if(InpOnlyCalc || !(InpAlPiv || InpAlTl || InpAlSr) || !(InpAlPopup || InpAlPush || InpAlMail || InpAlTon))
      return;
   if(neueKerze && InpAlPiv)
     {
      const int p = k - 1 - InpLen, nh = ArraySize(g_hp), nl = ArraySize(g_lp);
      if(nh > 0 && g_hp[nh - 1] == p) Senden("Neuer Pivot oben, mögliche Resistance " + Pr(g_o.r[p].high));
      if(nl > 0 && g_lp[nl - 1] == p) Senden("Neuer Pivot unten, möglicher Support " + Pr(g_o.r[p].low));
     }
   if(!(InpAlTl || InpAlSr) || (InpAlFreq == FR_SCHLUSS && !neueKerze))
      return;
   const int b = (InpAlFreq == FR_SCHLUSS) ? k - 1 : k;
   Aktuell();
   for(int j = 0; j < ArraySize(g_akt); j++)
     {
      const SLin l = g_akt[j];
      const int nr = l.art * 2 + (l.seite > 0 ? 1 : 0);
      if(!l.ok || !(l.art == 0 ? InpAlTl : InpAlSr) || zuletzt[nr] == g_o.r[b].time || (Rand(b, l.seite) - l.Preis(b)) * l.seite < 0)
         continue;
      zuletzt[nr] = g_o.r[b].time;
      Senden(LinName(l) + " bei " + Pr(l.Preis(b)) + " erreicht oder gebrochen, " + (l.seite > 0 ? "Hoch " : "Tief ") + Pr(Rand(b, l.seite)));
     }
  }
string LinName(const SLin &l) { return(l.art == 1 ? (l.seite > 0 ? "Resistance" : "Support") : (l.seite > 0 ? "Abwärtstrend" : "Aufwärtstrend")); }

//+------------------------------------------------------------------+
//| Zeichnen: Bilder                                                 |
//+------------------------------------------------------------------+
#define SCHRIFT "Segoe UI"
string g_res[];                // angelegte Bildressourcen
uint Argb(const color c) { return(ColorToARGB(c, 255)); }

color Misch(const color c, const color bg, const int transp)
  {
   const double a = 1.0 - MathMax(0, MathMin(100, transp)) / 100.0;
   int v = 0;
   for(int s = 0; s <= 16; s += 8)
      v |= (int)MathRound(((c >> s) & 255) * a + ((bg >> s) & 255) * (1.0 - a)) << s;
   return((color)v);
  }
color Grund() { return((color)ChartGetInteger(0, CHART_COLOR_BACKGROUND)); }
color Kontrast(const color bg) { return((bg & 255) + ((bg >> 8) & 255) + ((bg >> 16) & 255) > 384 ? C'40,40,40' : clrWhite); }

bool Res(const string name, const uint &px[], const int w, const int h)
  {
   if(!ResourceCreate(name, px, w, h, 0, 0, 0, COLOR_FORMAT_ARGB_NORMALIZE))
      return(false);
   for(int i = 0; i < ArraySize(g_res); i++)
      if(g_res[i] == name)
         return(true);
   const int n = ArraySize(g_res);
   ArrayResize(g_res, n + 1, 20);
   g_res[n] = name;
   return(true);
  }
string ResName(const string s) { return("::TSR2" + StringSubstr(g_pre, 5, 24) + s); }

// BUY/SELL-Schild mit Spitze, darunter (darüber) der Haken oder das X. res: 0 offen, 1 Gewinn, -1 Verlust
string Schild(const string text, const int dir, const int res)
  {
   const string name = ResName((dir > 0 ? "L" : "S") + IntegerToString(StringLen(text)) + IntegerToString(res + 1));
   for(int i = 0; i < ArraySize(g_res); i++)
      if(g_res[i] == name)
         return(name);
   uint tw = 0, th = 0;
   TextSetFont(SCHRIFT, -80, FW_BOLD);
   TextGetSize(text, tw, th);
   const int gap = 3, tip = 5, box = (int)th + 4, kreis = (res == 0) ? 0 : (int)th + 2, w = MathMax((int)tw + 10, kreis) | 1, mid = w / 2;
   const int h = gap + tip + box + (kreis > 0 ? 3 + kreis : 0);
   const uint fill = Argb(dir > 0 ? C'64,255,0' : C'255,0,0');
   uint px[];
   ArrayResize(px, w * h);
   ArrayInitialize(px, 0);
   for(int y = gap; y < gap + tip + box; y++)
     {
      const int half = (y < gap + tip) ? y - gap : mid, zeile = dir > 0 ? y : h - 1 - y;
      for(int x = mid - half; x <= mid + half; x++)
         px[zeile * w + x] = fill;
     }
   const int ty = gap + tip + box / 2;
   TextOut(text, mid, dir > 0 ? ty : h - 1 - ty, TA_CENTER | TA_VCENTER, px, w, h, Argb(dir > 0 ? clrBlack : clrWhite), COLOR_FORMAT_ARGB_NORMALIZE);
   if(kreis > 0)
     {
      const double rad = kreis / 2.0, my = dir > 0 ? h - rad : rad, mx = mid + 0.5;
      const uint cf = Argb(res > 0 ? C'8,153,129' : C'220,40,60'), ws = Argb(clrWhite);
      for(int y = 0; y < h; y++)
         for(int x = 0; x < w; x++)
           {
            const double a = (x + 0.5 - mx) / rad, b = (y + 0.5 - my) / rad;
            if(a * a + b * b > 1)
               continue;
            const double dick = 0.17;
            bool an;
            if(res > 0)
               an = Strecke(a, b, -0.45, 0.05, -0.12, 0.40) < dick || Strecke(a, b, -0.12, 0.40, 0.45, -0.35) < dick;
            else
               an = Strecke(a, b, -0.36, -0.36, 0.36, 0.36) < dick || Strecke(a, b, -0.36, 0.36, 0.36, -0.36) < dick;
            px[y * w + x] = an ? ws : cf;
           }
     }
   return(Res(name, px, w, h) ? name : "");
  }
double Strecke(const double x, const double y, const double x1, const double y1, const double x2, const double y2)
  {
   const double dx = x2 - x1, dy = y2 - y1;
   const double t = MathMax(0, MathMin(1, ((x - x1) * dx + (y - y1) * dy) / (dx * dx + dy * dy)));
   return(MathSqrt(MathPow(x - x1 - t * dx, 2) + MathPow(y - y1 - t * dy, 2)));
  }

//+------------------------------------------------------------------+
//| Zeichnen: Boxen                                                  |
//+------------------------------------------------------------------+
void Fest(const string n)
  {
   ObjectSetInteger(0, n, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, n, OBJPROP_HIDDEN, true);
  }
void Rechteck(const string n, const datetime t1, const double p1, const datetime t2, const double p2, const color c, const string tip)
  {
   ObjectCreate(0, n, OBJ_RECTANGLE, 0, t1, p1, t2, p2);
   ObjectSetInteger(0, n, OBJPROP_COLOR, c);
   ObjectSetInteger(0, n, OBJPROP_FILL, true);
   ObjectSetInteger(0, n, OBJPROP_BACK, true);
   ObjectSetString(0, n, OBJPROP_TOOLTIP, tip);
   Fest(n);
  }
void Linie(const string n, const datetime t1, const datetime t2, const double p, const color c, const ENUM_LINE_STYLE st, const int w, const string tip)
  {
   ObjectCreate(0, n, OBJ_TREND, 0, t1, p, t2, p);
   ObjectSetInteger(0, n, OBJPROP_COLOR, c);
   ObjectSetInteger(0, n, OBJPROP_STYLE, st);
   ObjectSetInteger(0, n, OBJPROP_WIDTH, w);
   ObjectSetString(0, n, OBJPROP_TOOLTIP, tip);
   Fest(n);
  }
void Text(const string n, const datetime t, const double p, const string s, const color c, const ENUM_ANCHOR_POINT a)
  {
   ObjectCreate(0, n, OBJ_TEXT, 0, t, p);
   ObjectSetString(0, n, OBJPROP_TEXT, s);
   ObjectSetString(0, n, OBJPROP_FONT, SCHRIFT);
   ObjectSetInteger(0, n, OBJPROP_FONTSIZE, 8);
   ObjectSetInteger(0, n, OBJPROP_COLOR, c);
   ObjectSetInteger(0, n, OBJPROP_ANCHOR, a);
   ObjectSetString(0, n, OBJPROP_TOOLTIP, "\n");
   Fest(n);
  }
datetime Zeit(const int k)                                // auch rechts von der letzten Kerze
  {
   return(k < g_o.n ? g_o.r[k].time : g_o.r[g_o.n - 1].time + (datetime)((long)(k - g_o.n + 1) * PeriodSeconds()));
  }
string Pr(const double p) { return(DoubleToString(p, _Digits)); }

double Null(const double x, const int stellen)           // kein "-0"
  {
   const double y = NormalizeDouble(x, stellen);
   return(y == 0 ? 0.0 : y);
  }
double Jetzt(const STrade &t)                             // Ergebnis in R, offene Trades zum aktuellen Kurs
  {
   return(t.exitBar >= 0 ? t.r : t.r + t.rest * (g_o.r[g_o.n - 1].close - t.entry) / (t.entry - t.sl));
  }

bool Offen(const int nr)                                  // Box per Klick geöffnet?
  {
   for(int i = 0; i < ArraySize(g_auf); i++)
      if(g_auf[i] == nr)
         return(true);
   return(false);
  }

// Preisschild: farbige Fläche mit Text. lage 1 = über dem Preis, -1 = darunter, 0 = mittig
void Plakette(const string n, const datetime t, const double p, const string s, const color bg, const color fg, const int lage, const bool rechts)
  {
   uint tw = 0, th = 0, px[];
   TextSetFont(SCHRIFT, -85, FW_BOLD);
   TextGetSize(s, tw, th);
   const int w = ((int)tw + 11) | 1, h = ((int)th + 5) | 1;
   ArrayResize(px, w * h);
   ArrayInitialize(px, Argb(bg));
   px[0] = px[w - 1] = px[w * (h - 1)] = px[w * h - 1] = 0;
   TextOut(s, w / 2, h / 2, TA_CENTER | TA_VCENTER, px, w, h, Argb(fg), COLOR_FORMAT_ARGB_NORMALIZE);
   const string res = ResName(StringSubstr(n, StringLen(g_pre)));
   if(!Res(res, px, w, h))
      return;
   ObjectCreate(0, n, OBJ_BITMAP, 0, t, p);
   ObjectSetString(0, n, OBJPROP_BMPFILE, res);
   ObjectSetInteger(0, n, OBJPROP_ANCHOR, rechts ? ANCHOR_LEFT : lage > 0 ? ANCHOR_LOWER : lage < 0 ? ANCHOR_UPPER : ANCHOR_CENTER);
   ObjectSetString(0, n, OBJPROP_TOOLTIP, "\n");
   Fest(n);
  }

int BoxEnde(const STrade &t) { return(t.exitBar < 0 ? g_o.n - 1 + MathMax(1, InpBoxAkt) : MathMax(t.exitBar, t.bar + 1)); }
bool Rechts(const STrade &t)                              // Preise neben die Box: gewählt oder Box zu schmal
  {
   return(InpBoxText == BTX_RECHTS || (BoxEnde(t) - t.bar) * (1 << (int)ChartGetInteger(0, CHART_SCALE)) < 100);
  }

void Boxen()
  {
   ObjectsDeleteAll(0, g_pre + "P");
   if(!InpBoxShow || Aus(0))
      return;
   const int ns = ArraySize(g_sg), n = ArraySize(g_tr);
   const bool nurAkt = (InpBoxArt == BOX_AKTUELL || Aus(KN_SIG));
//--- Schilder: alle Signale, bei Trades mit Haken oder X
   for(int j = MathMax(0, ns - InpBoxMax); j < ns; j++)
     {
      const int q = g_sg[j].tr, k = g_sg[j].k, d = g_sg[j].dir;
      if(nurAkt && (q < 0 || (q != n - 1 && !Offen(q))))
         continue;
      const string p = g_pre + "PS" + IntegerToString(j);
      ObjectCreate(0, p, OBJ_BITMAP, 0, g_o.r[k].time, d > 0 ? g_o.r[k].low : g_o.r[k].high);
      ObjectSetString(0, p, OBJPROP_BMPFILE, Schild(SigText(d), d, q < 0 ? 0 : g_tr[q].res));
      ObjectSetInteger(0, p, OBJPROP_ANCHOR, d > 0 ? ANCHOR_UPPER : ANCHOR_LOWER);
      ObjectSetInteger(0, p, OBJPROP_ZORDER, 5);
      ObjectSetString(0, p, OBJPROP_TOOLTIP, q < 0 ? SigText(d) + "  ·  " + ArtName(g_sg[j].art) + "\nnicht gezählt, ein Trade war noch offen" : Tipp(g_tr[q]));
      Fest(p);
     }
   if(InpWeg && !Aus(KN_SIG))
     {
      int z = 0;
      for(int k = g_done; k >= g_vor && z < InpBoxMax; k--)
        {
         const int i = k + g_off, s = (int)B10[i];
         if(s == 0 || B5[i] + B6[i] > 0)
            continue;
         Text(g_pre + "PX" + IntegerToString(z++), g_o.r[k].time, s > 0 ? g_o.r[k].low : g_o.r[k].high, "x", clrGray, s > 0 ? ANCHOR_UPPER : ANCHOR_LOWER);
        }
     }
   const color bg = Grund(), hell = Kontrast(bg), ct = Misch(InpColTP, bg, InpTransp), cs = Misch(InpColSL, bg, InpTransp);
   const int breit = MathMax(1, InpBoxBreit);
   const bool alte = (InpBoxArt == BOX_KURZ || InpBoxArt == BOX_STRICHE || InpBoxArt == BOX_ALLE) && !Aus(KN_SIG);
   for(int i = MathMax(0, n - 1000); i < n; i++)
     {
      const STrade t = g_tr[i];
      const bool letzte = (i == n - 1), auf = Offen(i), voll = auf || (letzte && InpBoxArt != BOX_LABELS && !Aus(KN_BOX)), offen = (t.exitBar < 0);
      if(!voll && (letzte || !alte || i < n - InpBoxMax))
         continue;
      const string p = g_pre + "P" + IntegerToString(i), tip = Tipp(t);
      int r = BoxEnde(t);
      if(!voll && InpBoxArt != BOX_ALLE)
         r = t.bar + breit;
      const datetime t1 = g_o.r[t.bar].time, t2 = Zeit(r);
//--- Ziel der grünen Fläche: festes Ziel, sonst der Ausstieg oder der laufende Kurs (nur im Gewinn)
      double ziel = t.tp;
      if(InpExit == AX_TP3)
         ziel = TpPreis(t.entry, MathAbs(t.entry - t.sl), t.dir, 2);
      const bool frei = (ziel == 0);
      if(frei)
         ziel = GrueneKante(t);
      if(InpBoxArt == BOX_STRICHE && !auf)
        {
         if(!frei || offen || t.res > 0)
            Linie(p + "a", t1, t2, ziel, InpColTP, STYLE_SOLID, 2, tip);
         Linie(p + "b", t1, t2, t.sl, InpColSL, STYLE_SOLID, 2, tip);
        }
      else
        {
         Rechteck(p + "a", t1, t.entry, t2, ziel, ct, tip);
         Rechteck(p + "b", t1, t.entry, t2, t.sl, cs, tip);
        }
      Linie(p + "c", t1, t2, t.entry, hell, STYLE_SOLID, 1, tip);
      if(!voll)
         continue;
      if(InpUrspr)                                       // die Linie oder Zone, aus der das Signal kam
        {
         ObjectCreate(0, p + "q", OBJ_TREND, 0, g_o.r[t.l.x1].time, t.l.y1, t1, t.l.Preis(t.bar));
         ObjectSetInteger(0, p + "q", OBJPROP_COLOR, C'246,196,83');
         ObjectSetInteger(0, p + "q", OBJPROP_STYLE, STYLE_DOT);
         ObjectSetString(0, p + "q", OBJPROP_TOOLTIP, "Daraus kam das Signal: " + ArtName(t.art) + " bei " + Pr(t.l.Preis(t.sig)));
         Fest(p + "q");
        }
      if(InpExit == AX_TP3)
         for(int j = 0; j < 3; j++)
           {
            const double y = TpPreis(t.entry, MathAbs(t.entry - t.sl), t.dir, j);
            const string s = "TP" + IntegerToString(j + 1);
            Linie(p + "t" + IntegerToString(j), t1, t2, y, InpColTP, STYLE_DOT, 1, s + " " + Pr(y));
            Text(p + "u" + IntegerToString(j), t1, y, s + " ", InpColTP, ANCHOR_RIGHT);
           }
      if(offen && MathAbs(t.stop - t.sl) > _Point / 2)
        {
         Linie(p + "d", t1, t2, t.stop, InpColSL, STYLE_DASH, 1, "Stop jetzt " + Pr(t.stop));
         Text(p + "e", t1, t.stop, "Stop " + Pr(t.stop) + " ", InpColSL, ANCHOR_RIGHT);
        }
      if(InpBoxText == BTX_AUS)
         continue;
      const bool re = Rechts(t);
      const datetime tm = re ? t2 : Zeit((t.bar + r) / 2);
      const double nah = 0.05 * MathAbs(t.entry - t.sl);
      const string er = offen ? "" : "  " + RText(t.r);    // Ergebnis an das Schild, an dem der Trade endete
      const bool amZiel = (!offen && !frei && MathAbs(t.aus - ziel) < nah), amStop = (!offen && MathAbs(t.aus - t.sl) < nah), amEntry = (!offen && MathAbs(t.aus - t.entry) < nah);
      if(!frei)
         Plakette(p + "x", tm, ziel, "TP " + Pr(ziel) + (amZiel ? er : ""), InpColTP, clrWhite, t.dir, re);
      if(frei && offen)                                  // laufendes Ergebnis
         Text(p + "w", tm, ziel, ErgText(t, " "), Jetzt(t) >= 0 ? InpColTP : InpColSL, t.dir > 0 ? ANCHOR_LOWER : ANCHOR_UPPER);
      if(!offen && !amZiel && !amStop && !amEntry)
         Text(p + "w", t2, t.aus, ErgText(t, " "), t.r >= 0 ? InpColTP : InpColSL, ANCHOR_LEFT);
      Plakette(p + "z", tm, t.sl, "SL " + Pr(t.sl) + (amStop ? er : ""), InpColSL, clrWhite, -t.dir, re);
      Plakette(p + "y", tm, t.entry, "Entry " + Pr(t.entry) + (amEntry ? er : ""), clrWhite, C'20,24,34', 0, re);
     }
  }

//+------------------------------------------------------------------+
//| Zeichnen: Trendlinien und Zonen (Stand von jetzt)                |
//+------------------------------------------------------------------+
void Strich(const string n, const SLin &l, const color c, const ENUM_LINE_STYLE st, const bool lang)
  {
   ObjectCreate(0, n, OBJ_TREND, 0, g_o.r[l.x1].time, l.y1, g_o.r[l.x2].time, l.Preis(l.x2));
   ObjectSetInteger(0, n, OBJPROP_COLOR, c);
   ObjectSetInteger(0, n, OBJPROP_STYLE, st);
   ObjectSetInteger(0, n, OBJPROP_WIDTH, st == STYLE_SOLID ? MathMax(1, InpDick) : 1);
   ObjectSetInteger(0, n, OBJPROP_BACK, true);
   ObjectSetInteger(0, n, OBJPROP_RAY_LEFT, lang && (InpTlExt == EX_LINKS || InpTlExt == EX_BEIDE));
   ObjectSetInteger(0, n, OBJPROP_RAY_RIGHT, lang && (InpTlExt == EX_RECHTS || InpTlExt == EX_BEIDE));
   ObjectSetString(0, n, OBJPROP_TOOLTIP, LinName(l) + (l.ok ? " " : " (gebrochen) ") + Pr(l.Preis(g_o.n - 1)));
   Fest(n);
  }

int ZonenEnde(const SLin &l, const int k)
  {
   int e = k;
   if(!InpBoxShow || Aus(0) || InpBoxArt == BOX_STRICHE)
      return(e);
   const int n = ArraySize(g_tr);
   const bool alle = (InpBoxArt == BOX_ALLE || InpBoxArt == BOX_KURZ) && !Aus(KN_SIG);
   const double z1 = MathMin(l.y1, l.y1 - l.seite * l.dick), z2 = MathMax(l.y1, l.y1 - l.seite * l.dick);
   for(int i = MathMax(0, n - 1000); i < n; i++)
     {
      const STrade t = g_tr[i];
      if(!(Offen(i) || (i == n - 1 && InpBoxArt != BOX_LABELS && !Aus(KN_BOX)) || (alle && i < n - 1 && i >= n - InpBoxMax)) || BoxEnde(t) <= l.x1)
         continue;
      double ziel = t.tp;
      if(InpExit == AX_TP3)
         ziel = TpPreis(t.entry, MathAbs(t.entry - t.sl), t.dir, 2);
      if(ziel == 0)
         ziel = GrueneKante(t);
      if(MathMin(ziel, t.sl) < z2 && MathMax(ziel, t.sl) > z1)
         e = MathMin(e, t.bar);
     }
   return(e);
  }

void Linien()
  {
   ObjectsDeleteAll(0, g_pre + "L");
   if(Aus(KN_LIN))
      return;
   const int k = g_o.n - 1;
   const color bg = Grund(), hell = Kontrast(bg);
   for(int j = 0; j < ArraySize(g_akt); j++)
     {
      const SLin l = g_akt[j];
      const string p = g_pre + "L" + IntegerToString(j);
      const color c = (l.seite < 0) ? InpColH : InpColL, matt = Misch(c, bg, 50);
      const ENUM_ANCHOR_POINT an = (l.seite < 0) ? ANCHOR_UPPER : ANCHOR_LOWER;
      if(l.art == 0)
        {
         if(!l.ok)
           {
            if(InpTlWeg)
               Strich(p + "a", l, matt, STYLE_DOT, true);
            continue;
           }
         if(InpTlExt != EX_KEINE)
            Strich(p + "b", l, matt, STYLE_DASH, true);
         Strich(p + "a", l, c, STYLE_SOLID, false);
         if(InpTlText)
           {
            const int m = (l.x2 + k) / 2;
            Text(p + "t", g_o.r[m].time, l.Preis(m), LinName(l) + ": " + Pr(l.Preis(k)), c, an);
           }
         continue;
        }
      if(!l.ok)
         continue;
      const double innen = l.y1 - l.seite * l.dick;
      const string tip = LinName(l) + " " + Pr(l.y1);
      const int ende = ZonenEnde(l, k);                  // vor einer Box aufhören: MT5 mischt sonst die Farben
      if(ende > l.x1)
         Rechteck(p + "a", g_o.r[l.x1].time, l.y1, g_o.r[ende].time, innen, Misch(c, bg, 70), tip);
      if(ende < k)
        {
         Linie(p + "b", g_o.r[MathMax(ende, l.x1)].time, g_o.r[k].time, l.y1, c, STYLE_SOLID, 1, tip);
         Linie(p + "c", g_o.r[MathMax(ende, l.x1)].time, g_o.r[k].time, innen, c, STYLE_DOT, 1, tip);
        }
      if(InpSrText)
         Text(p + "t", g_o.r[(l.x1 + (ende > l.x1 ? ende : k)) / 2].time, (l.y1 + innen) / 2, LinName(l) + ": " + Pr(l.y1), Misch(c, hell, 45), ANCHOR_CENTER);
     }
  }

string LinMerk()                                          // hat sich an den Linien etwas geändert?
  {
   string s = IntegerToString(g_o.n) + "|" + IntegerToString(g_klein);
   for(int j = 0; j < ArraySize(g_akt); j++)
      s += "|" + IntegerToString(g_akt[j].x1) + "," + IntegerToString(g_akt[j].x2) + (g_akt[j].ok ? "+" : "-");
   return(s);
  }
double GrueneKante(const STrade &t)
  {
   const double y = (t.exitBar >= 0) ? t.aus : g_o.r[g_o.n - 1].close;
   return((y - t.entry) * t.dir > 0 ? y : t.entry);
  }
string ErgText(const STrade &t, const string lz) { return(t.exitBar < 0 ? lz + "läuft " + RText(Jetzt(t)) : " " + Grundtext(t.grund) + " " + RText(t.r)); }
string Tipp(const STrade &t)
  {
   return(StringFormat("%s  ·  %s\nEntry %s\nSL %s%s\n%s", SigText(t.dir), ArtName(t.art), Pr(t.entry), Pr(t.sl), t.tp > 0 ? "\nTP " + Pr(t.tp) : "",
                       t.exitBar < 0 ? "offen" : Grundtext(t.grund) + " bei " + Pr(t.aus) + ", " + RText(t.r)));
  }

void Laufend()                                            // offener Trade ohne festes Ziel: Fläche und Text folgen dem Kurs
  {
   const int i = ArraySize(g_tr) - 1;
   const string p = g_pre + "P" + IntegerToString(i);
   if(!InpBoxShow || Aus(KN_BOX) || i < 0 || g_tr[i].exitBar >= 0 || g_tr[i].tp > 0 || ObjectFind(0, p + "a") < 0)
      return;
   if(InpExit == AX_TP3)
      return;
   const double y = GrueneKante(g_tr[i]);
   if(InpBoxArt == BOX_STRICHE)
      ObjectSetDouble(0, p + "a", OBJPROP_PRICE, 0, y);
   ObjectSetDouble(0, p + "a", OBJPROP_PRICE, 1, y);
   if(ObjectFind(0, p + "w") < 0)
      return;
   ObjectSetDouble(0, p + "w", OBJPROP_PRICE, 0, y);
   ObjectSetInteger(0, p + "w", OBJPROP_COLOR, Jetzt(g_tr[i]) >= 0 ? InpColTP : InpColSL);
   ObjectSetString(0, p + "w", OBJPROP_TEXT, ErgText(g_tr[i], InpBoxText == BTX_MITTE ? "" : " "));
  }

//+------------------------------------------------------------------+
//| Zeichnen: Tabellen                                               |
//+------------------------------------------------------------------+
struct SZelle { string t; color fg, bg; bool fett; };
class CTafel
  {
public:
   int               id, sp, ze, w, h, kx, ky, kg;       // kx, ky, kg: Knopf zum Minimieren
   SZelle            z[];
   bool              quer[];                             // Zeile geht über die ganze Breite
   void              Neu(const int nr, const int spalten) { id = nr; sp = spalten; ze = 0; ArrayResize(z, 0); ArrayResize(quer, 0); }
   void              Zeile(const bool ueberAlles = false)
     {
      ze++;
      ArrayResize(z, ze * sp);
      ArrayResize(quer, ze);
      quer[ze - 1] = ueberAlles;
      for(int s = 0; s < sp; s++)
         Setz(s, "", clrWhite, C'22,25,35');
     }
   void              Setz(const int s, const string t, const color fg, const color bg, const bool fett = false)
     {
      const int i = (ze - 1) * sp + s;
      z[i].t = t; z[i].fg = fg; z[i].bg = bg; z[i].fett = fett;
     }
   void              Zeig(const string titel, const int font, const ENUM_TA_POS pos, const bool klein);
   void              Platz(const ENUM_TA_POS pos);
  };

void CTafel::Zeig(const string titel, const int font, const ENUM_TA_POS pos, const bool klein)
  {
   const int size = -10 * MathMax(6, font), n = klein ? 0 : ze;
   int cw[];
   ArrayResize(cw, sp);
   ArrayInitialize(cw, 0);
   uint tw = 0, th = 0;
   TextSetFont(SCHRIFT, size, FW_BOLD);
   TextGetSize("Äg", tw, th);
   const int rh = (int)th + 4, pad = MathMax(4, (int)th / 3);
   int ganz = 0;
   for(int y = 0; y < n; y++)
      for(int s = 0; s < sp; s++)
        {
         if(z[y * sp + s].t == "")
            continue;
         uint a = 0, b = 0;
         TextGetSize(z[y * sp + s].t, a, b);
         if(quer[y])
            ganz = MathMax(ganz, (int)a + 2 * pad);
         else
            cw[s] = MathMax(cw[s], (int)a + 2 * pad);
        }
   TextGetSize(titel, tw, th);
   ganz = MathMax(ganz, (int)tw + 3 * pad + rh);
   int sum = 0;
   for(int s = 0; s < sp; s++)
      sum += cw[s];
   for(int s = 0; sum < ganz && n > 0; s = (s + 1) % sp) { cw[s]++; sum++; }
   w = MathMax(sum, ganz) + 2;
   h = rh * (n + 1) + 2;
   uint px[];
   ArrayResize(px, w * h);
   const uint rand = Argb(C'70,76,96'), kopf = Argb(C'38,42,58');
   ArrayInitialize(px, rand);
   for(int y = 1; y <= rh; y++)
      for(int x = 1; x < w - 1; x++)
         px[y * w + x] = kopf;
   for(int y = 0; y < n; y++)
     {
      int x0 = 1;
      for(int s = 0; s < sp; s++)
        {
         const uint c = Argb(quer[y] ? z[y * sp].bg : z[y * sp + s].bg);
         for(int yy = 1 + rh * (y + 1); yy < rh * (y + 2); yy++)
            for(int x = x0; x < x0 + cw[s]; x++)
               px[yy * w + x] = c;
         x0 += cw[s];
        }
     }
//--- Knopf
   kg = rh - 6;
   kx = w - 1 - kg - 4;
   ky = 4;
   for(int y = 0; y < kg; y++)
      for(int x = 0; x < kg; x++)
        {
         const bool rnd = (x == 0 || y == 0 || x == kg - 1 || y == kg - 1);
         const bool sym = klein ? ((x == 3 || x == kg - 4 || y == 3 || y == kg - 4) && x >= 3 && y >= 3 && x <= kg - 4 && y <= kg - 4) : (y == kg / 2 && x >= 3 && x <= kg - 4);
         px[(ky + y) * w + kx + x] = (rnd || sym) ? Argb(C'190,195,210') : kopf;
        }
   TextOut(titel, pad, 1 + rh / 2, TA_LEFT | TA_VCENTER, px, w, h, Argb(clrWhite), COLOR_FORMAT_ARGB_NORMALIZE);
   for(int fett = 0; fett < 2; fett++)
     {
      TextSetFont(SCHRIFT, size, fett == 1 ? FW_BOLD : FW_NORMAL);
      for(int y = 0; y < n; y++)
        {
         int x0 = 1;
         for(int s = 0; s < sp; s++)
           {
            const SZelle c = z[y * sp + s];
            if(c.t != "" && c.fett == (fett == 1))
               TextOut(c.t, quer[y] ? w / 2 : x0 + cw[s] / 2, 1 + rh * (y + 1) + rh / 2, TA_CENTER | TA_VCENTER, px, w, h, Argb(c.fg), COLOR_FORMAT_ARGB_NORMALIZE);
            x0 += cw[s];
           }
        }
     }
   const string res = ResName("T" + IntegerToString(id)), o = g_pre + "T" + IntegerToString(id);
   if(!Res(res, px, w, h))
      return;
   if(ObjectFind(0, o) < 0)
     {
      ObjectCreate(0, o, OBJ_BITMAP_LABEL, 0, 0, 0);
      ObjectSetInteger(0, o, OBJPROP_ZORDER, 10);
      ObjectSetString(0, o, OBJPROP_TOOLTIP, "\n");
      Fest(o);
     }
   ObjectSetString(0, o, OBJPROP_BMPFILE, res);
   Platz(pos);
  }

void CTafel::Platz(const ENUM_TA_POS pos)
  {
   const string o = g_pre + "T" + IntegerToString(id);
   const int cw = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS), ch = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS);
   const int sp3 = (int)pos % 3;
   const bool unten = (pos >= POS_UL);
   ObjectSetInteger(0, o, OBJPROP_XDISTANCE, sp3 == 0 ? 8 : sp3 == 1 ? (cw - w) / 2 : cw - w - 8);
   ObjectSetInteger(0, o, OBJPROP_YDISTANCE, unten ? ch - h - 8 : 24);
  }

CTafel g_t1, g_t2;

void Reihe(CTafel &t, const string a, const string b, const color c, const bool hell)
  {
   const color bg = hell ? C'34,37,48' : C'22,25,35';
   t.Zeile();
   t.Setz(0, a, C'165,170,185', bg);
   t.Setz(1, b, c, bg, true);
  }

void TaTafel()
  {
   if(!InpTaShow || Aus(0))
      return;
   const int k = g_o.n - 1, i = k + g_off, n = ArraySize(g_tr), ns = ArraySize(g_sg);
   const double c = g_o.r[k].close;
   const color ws = clrWhite, gut = C'60,200,130', schlecht = C'255,95,105', grau = C'150,155,170';
   int auf = 0, ab = 0;
   double sup = 0, res = 0;
   for(int j = 0; j < ArraySize(g_akt); j++)
     {
      const SLin l = g_akt[j];
      if(!l.ok)
         continue;
      const double p = l.Preis(k);
      if(l.art == 0 && (c - p) * l.seite <= 0) { if(l.seite < 0) auf++; else ab++; }
      if(l.art == 1 && l.seite < 0 && p < c && p > sup) sup = p;
      if(l.art == 1 && l.seite > 0 && p > c && (res == 0 || p < res)) res = p;
     }
   const int tr = (auf > 0 && ab == 0) ? 1 : (ab > 0 && auf == 0) ? -1 : 0;
   const string trend = (tr > 0) ? "AUFWÄRTSTREND" : (tr < 0) ? "ABWÄRTSTREND" : (auf > 0) ? "ZWISCHEN DEN LINIEN" : "KEINE TRENDLINIE";
   const string tl = IntegerToString(auf) + " ▲   " + IntegerToString(ab) + " ▼";
   const string sr = res > 0 ? Pr(res) + StringFormat("  (%+.2f %%)", 100 * (res - c) / c) : "–", ss = sup > 0 ? Pr(sup) + StringFormat("  (%+.2f %%)", 100 * (sup - c) / c) : "–";
   const string sig = (ns > 0) ? SigText(g_sg[ns - 1].dir) + " vor " + IntegerToString(k - g_sg[ns - 1].k) + (k - g_sg[ns - 1].k == 1 ? " Kerze" : " Kerzen") : "–";
   const string art = (ns > 0) ? ArtName(g_sg[ns - 1].art) : "–";
   const bool offen = (n > 0 && g_tr[n - 1].exitBar < 0);
   const double er = offen ? Jetzt(g_tr[n - 1]) : 0;
   const string pos = offen ? (g_tr[n - 1].dir > 0 ? "Long " : "Short ") + RText(er) : "keiner";
   const string stop = offen ? Pr(g_tr[n - 1].stop) + " / " + (g_tr[n - 1].tp > 0 ? Pr(g_tr[n - 1].tp) : "offen") : "–";
   string merk = StringFormat("%d|%d|%s|%s|%s|%s|%s|%s|%s", g_klein, tr, tl, sr, ss, sig, art, pos, stop);
   string fz = "", mz = "";
   if(InpF1)
      fz = TfName(g_htfTF) + "-Trend " + (g_warten ? "lädt" : Pfeil((int)B11[i - 1]));
   if(InpF2 > 0)
      fz += (fz == "" ? "" : "  ·  ") + StringFormat("ADX %.0f / %.0f", g_o.adx[k], InpF2);
   if(InpF3 > 0)
      fz += (fz == "" ? "" : "  ·  ") + "EMA " + IntegerToString(InpF3) + " " + Pfeil(Seite(c - g_o.ema[k]));
   if(InpF4 > 0)
      fz += (fz == "" ? "" : "  ·  ") + StringFormat("Volumen %.1f / %.1f", VolFaktor(k), InpF4);
   if(InpF5 > 0)
      fz += (fz == "" ? "" : "  ·  ") + "ab " + IntegerToString(InpF5) + " Berührungen";
   if(InpRichtung != RI_BEIDE)
      fz += (fz == "" ? "" : "  ·  ") + (InpRichtung == RI_LONG ? "nur Long" : "nur Short");
   int ho = 0, ru = 0;
   for(int j = 0; j < g_listeN; j++)
     {
      const bool da = g_liste[j].Load(600, 0) && g_liste[j].n > HtfMin();
      const int d = da ? g_liste[j].Trend(g_liste[j].n - 1) : 0;
      if(d > 0) ho++;
      if(d < 0) ru++;
      mz += (j > 0 ? "   " : "") + TfName(g_liste[j].tf) + " " + Pfeil(d);
     }
   merk += fz + "|" + mz;
   if(merk == g_taAlt)
      return;
   g_taAlt = merk;
   const color ct = (tr > 0) ? C'19,130,60' : (tr < 0) ? C'190,40,45' : C'96,100,112';
   g_t1.Neu(1, 2);
   g_t1.Zeile(true);
   g_t1.Setz(0, trend, ws, ct, true);
   Reihe(g_t1, "Trendlinien", tl, ws, false);
   Reihe(g_t1, "Nächste Resistance", sr, res > 0 ? schlecht : grau, true);
   Reihe(g_t1, "Nächster Support", ss, sup > 0 ? C'70,150,255' : grau, false);
   Reihe(g_t1, "Letztes Signal", sig, ns > 0 ? (g_sg[ns - 1].dir > 0 ? gut : schlecht) : grau, true);
   Reihe(g_t1, "Signalart", art, ns > 0 ? ws : grau, false);
   Reihe(g_t1, "Gedachter Trade", pos, !offen ? grau : er >= 0 ? gut : schlecht, true);
   Reihe(g_t1, "Stop / Ziel", stop, offen ? ws : grau, false);
   if(fz != "")
     {
      g_t1.Zeile(true);
      g_t1.Setz(0, "Filter: " + fz, C'246,196,83', C'22,25,35');
     }
   if(g_listeN > 0)
     {
      g_t1.Zeile(true);
      g_t1.Setz(0, mz, ws, ho == g_listeN ? C'56,130,60' : ru == g_listeN ? C'190,60,60' : C'34,37,48');
     }
   g_t1.Zeig(g_kurz + "  ·  " + _Symbol + " " + TfName(_Period) + ((g_klein & KN_DASH) != 0 ? "  ·  " + trend : ""), InpTaFont, InpTaPos, (g_klein & KN_DASH) != 0);
  }

string ArtText(const int art, const double rr)
  {
   if(art == AX_ZONE) return("Nächste Zone");
   if(art == AX_TP3)  return(StringFormat("TP %.4g/%.4g/%.4g", InpTp1, InpTp2, InpTp3));
   return(art == AX_GEGEN ? "Gegensignal" : StringFormat("Ziel 1:%.4g", rr));
  }

void BtZeile(const string name, const int n, const int win, const double brutto, const double netto, const color b)
  {
   const color ws = C'215,218,228', gut = C'60,200,130', schlecht = C'255,95,105';
   g_t2.Zeile();
   g_t2.Setz(0, name, ws, b, true);
   g_t2.Setz(1, IntegerToString(n), ws, b);
   g_t2.Setz(2, n > 0 ? StringFormat("%.1f%%", 100.0 * win / n) : "–", ws, b);
   g_t2.Setz(3, StringFormat("%+.0f R", Null(brutto, 0)), Null(brutto, 0) >= 0 ? gut : schlecht, b);
   g_t2.Setz(4, StringFormat("%+.0f R", Null(netto, 0)), Null(netto, 0) >= 0 ? gut : schlecht, b, true);
   g_t2.Setz(5, n > 0 ? StringFormat("%+.2f R", Null(netto / n, 2)) : "–", n == 0 || Null(netto / n, 2) >= 0 ? gut : schlecht, b);
  }

void BtTafel()
  {
   if(!InpBtShow || Aus(0) || ArraySize(g_stat) == 0)
      return;
   const color bg = C'22,25,35', kopf = C'34,37,48', grau = C'165,170,185';
   g_t2.Neu(2, 6);
   g_t2.Zeile();
   const string k[6] = {"Ausstieg", "Trades", "Treffer", "Summe", "nach Kosten", "je Trade"};
   for(int s = 0; s < 6; s++)
      g_t2.Setz(s, k[s], grau, kopf, true);
   for(int i = 1; i < ArraySize(g_stat); i++)
     {
      const SStat t = g_stat[i];
      const bool mein = (t.art == InpExit && (t.art != AX_ZIEL || MathAbs(t.rr - InpRR) < 1e-9));
      BtZeile(ArtText(t.art, t.rr), t.n, t.win, t.brutto, t.netto, mein ? C'62,56,24' : bg);
     }
//--- je Signalart, mit dem Ausstieg der Boxen
   g_t2.Zeile(true);
   g_t2.Setz(0, "Je Signal, Ausstieg: " + ArtText(InpExit, InpRR), grau, kopf, true);
   const int arten = (InpSTl ? 1 : 0) | (InpSSr ? 2 : 0)
                     | (InpSAb ? 4 : 0) | (InpSFa ? 8 : 0) | (InpSRe ? 16 : 0)
                     ;
   for(int a = 0; a < ART_N; a++)
     {
      if((arten & (1 << a)) == 0)
         continue;
      int n = 0, win = 0;
      double b = 0, z = 0;
      for(int j = 0; j < ArraySize(g_tr); j++)
         if(g_tr[j].exitBar >= 0 && (g_tr[j].art & (1 << a)) != 0)
           {
            n++;
            win += (g_tr[j].res > 0) ? 1 : 0;
            b += g_tr[j].r;
            z += g_tr[j].r - g_tr[j].kost;
           }
      BtZeile(ArtName(1 << a), n, win, b, z, bg);
     }
   g_t2.Zeile(true);
   g_t2.Setz(0, "Rückrechnung seit " + TimeToString(g_o.r[g_vor].time, TIME_DATE), C'140,145,160', kopf);
   g_t2.Zeig("Backtest im Chart", InpBtFont, InpBtPos, (g_klein & KN_BT) != 0);
  }

//+------------------------------------------------------------------+
//| Zeichnen: Kerzen-Countdown an der Bid-Linie                      |
//+------------------------------------------------------------------+
long Rest(const ENUM_TIMEFRAMES tf)
  {
   const long ps = PeriodSeconds(tf), jetzt = (long)TimeTradeServer();
   const long t0 = (long)iTime(_Symbol, tf, 0);
   if(tf == PERIOD_MN1)
     {
      MqlDateTime d;
      TimeToStruct((datetime)jetzt, d);
      d.day = 1; d.hour = d.min = d.sec = 0;
      if(++d.mon > 12) { d.mon = 1; d.year++; }
      return((long)StructToTime(d) - jetzt);
     }
   if(t0 > 0 && t0 + ps > jetzt && jetzt >= t0)
      return(t0 + ps - jetzt);
   if(tf == PERIOD_W1 && t0 > 0)
      return(ps - MathAbs(jetzt - t0) % ps);
   return(ps - jetzt % ps);                              // Pause im Handel: weiter nach der Uhr
  }
string RestText(const long s)
  {
   if(s >= 86400) return(StringFormat("%dT %02d:%02d:%02d", (int)(s / 86400), (int)(s % 86400 / 3600), (int)(s % 3600 / 60), (int)(s % 60)));
   if(s >= 3600)  return(StringFormat("%02d:%02d:%02d", (int)(s / 3600), (int)(s % 3600 / 60), (int)(s % 60)));
   return(StringFormat("%02d:%02d", (int)(s / 60), (int)(s % 60)));
  }

void Countdown()
  {
   const string o = g_pre + "U";
   int x = 0, y = 0, x2 = 0, y2 = 0;
   if(!InpCdShow || Aus(KN_TM) || g_o.n < 1 || !ChartTimePriceToXY(0, 0, g_o.r[g_o.n - 1].time, g_o.r[g_o.n - 1].close, x, y))
     {
      ObjectDelete(0, o);
      return;
     }
//--- höhere Zeitebenen oben, tiefere unten, der Chart liegt auf der Bid-Linie
   ENUM_TIMEFRAMES tf[];
   string l[];
   ArrayResize(tf, 1);
   tf[0] = _Period;
   const int m = StringSplit(InpCdListe, ',', l);
   for(int i = 0; i < m && ArraySize(tf) < 9; i++)
     {
      const ENUM_TIMEFRAMES t = TfVon(l[i]);
      bool schon = (t == PERIOD_CURRENT);
      for(int j = 0; j < ArraySize(tf); j++)
         schon = schon || tf[j] == t;
      if(schon)
         continue;
      int p = ArraySize(tf);
      ArrayResize(tf, p + 1);
      for(; p > 0 && PeriodSeconds(tf[p - 1]) < PeriodSeconds(t); p--)
         tf[p] = tf[p - 1];
      tf[p] = t;
     }
   const int n = ArraySize(tf);
   string a[], b[];
   color  c[];
   ArrayResize(a, n);
   ArrayResize(b, n);
   ArrayResize(c, n);
   int w1 = 0, w2 = 0, akt = 0;
   uint tw = 0, th = 0;
   TextSetFont("Arial", -10 * MathMax(6, InpCdFont), FW_BOLD);
   for(int i = 0; i < n; i++)
     {
      const long s = Rest(tf[i]), alt = PeriodSeconds(tf[i]) - s;
      if(tf[i] == _Period)
         akt = i;
      a[i] = (tf[i] == _Period ? "<--- " : "") + TfName(tf[i]);
      b[i] = " - " + RestText(s);
      c[i] = (InpCdOrange > 0 && s <= InpCdOrange) ? clrOrange : (InpCdRot > 0 && s <= InpCdRot) ? clrRed : (InpCdGruen > 0 && alt < InpCdGruen) ? clrLime :
             tf[i] == _Period ? clrWhite : clrSilver;
      TextGetSize(a[i], tw, th);
      w1 = MathMax(w1, (int)tw);
      TextGetSize(b[i], tw, th);
      w2 = MathMax(w2, (int)tw);
     }
   const int rh = (int)th + 4, w = w1 + w2 + 16, h = n * (rh + 2) + 4;
   uint px[];
   ArrayResize(px, w * h);
   ArrayInitialize(px, Argb(C'20,20,20'));
   for(int yy = 0; yy < h; yy++)
      for(int xx = 0; xx < w; xx++)
         if(yy == 0 || xx == 0 || yy == h - 1 || xx == w - 1)
            px[yy * w + xx] = Argb(clrSilver);
   for(int i = 0; i < n; i++)
     {
      const int o1 = 3 + i * (rh + 2), u1 = o1 + rh - 1;
      const uint rc = Argb(i == akt ? clrGold : clrDimGray);
      for(int xx = 3; xx < w - 3; xx++) { px[o1 * w + xx] = rc; px[u1 * w + xx] = rc; }
      for(int yy = o1; yy <= u1; yy++)  { px[yy * w + 3] = rc; px[yy * w + w - 4] = rc; }
      const uint fa = Argb(i == akt ? clrWhite : clrSilver);
      TextOut(a[i], 8 + w1, o1 + rh / 2, TA_RIGHT | TA_VCENTER, px, w, h, fa, COLOR_FORMAT_ARGB_NORMALIZE);
      TextOut(b[i], 8 + w1, o1 + rh / 2, TA_LEFT | TA_VCENTER, px, w, h, Argb(c[i]), COLOR_FORMAT_ARGB_NORMALIZE);
     }
//--- rechts neben einer offenen Box bleiben
   int links = x + InpCdX;
   const int t = ArraySize(g_tr) - 1;
   if(InpBoxShow && !Aus(KN_BOX) && t >= 0 && g_tr[t].exitBar < 0 && InpBoxArt != BOX_LABELS && ChartTimePriceToXY(0, 0, Zeit(g_o.n - 1 + MathMax(1, InpBoxAkt)), g_tr[t].entry, x2, y2))
     {
      links = MathMax(links, x2 + 8);
      int xa = 0;                                         // die Preise ragen aus der Box heraus
      if(InpBoxText != BTX_AUS && Rechts(g_tr[t]))
         links = MathMax(links, x2 + 118);
      else
         if(InpBoxText != BTX_AUS && ChartTimePriceToXY(0, 0, g_o.r[g_tr[t].bar].time, g_tr[t].entry, xa, y2))
            links = MathMax(links, (xa + x2) / 2 + 66);
     }
   if(!Res(ResName("U"), px, w, h))
      return;
   if(ObjectFind(0, o) < 0)
     {
      ObjectCreate(0, o, OBJ_BITMAP_LABEL, 0, 0, 0);
      ObjectSetString(0, o, OBJPROP_TOOLTIP, "\n");
      Fest(o);
     }
   ObjectSetString(0, o, OBJPROP_BMPFILE, ResName("U"));
   ObjectSetInteger(0, o, OBJPROP_XDISTANCE, links);
   ObjectSetInteger(0, o, OBJPROP_YDISTANCE, y - (3 + akt * (rh + 2) + rh / 2));
  }

//+------------------------------------------------------------------+
//| Zeichnen: Knopfleiste                                            |
//+------------------------------------------------------------------+
int g_mnX[6], g_mnB[6], g_mnN = 0, g_mnW = 0, g_mnH = 0;  // rechter Rand und Teil je Knopf

void Menue()
  {
   const string o = g_pre + "M";
   ObjectDelete(0, o);
   if(!InpMenue)
      return;
   const int    bit[5] = {KN_LIN, KN_SIG, KN_BOX, KN_TM, KN_ALLES};
   const string na[5]  = {"Linien", "Signale", "Box", "Zeit", "Alles aus"};
   const bool   weg = Aus(0);
   string t[5];
   int    x[5];
   uint   a = 0, b = 0;
   TextSetFont(SCHRIFT, -80, FW_NORMAL);
   g_mnN = 0;
   g_mnW = 1;
   for(int j = (weg ? 4 : 0); j < 5; j++)
     {
      if((!InpBoxShow && (bit[j] == KN_SIG || bit[j] == KN_BOX)) || (!InpCdShow && bit[j] == KN_TM))
         continue;
      t[g_mnN] = weg ? g_kurz + " einblenden" : na[j];
      TextGetSize(t[g_mnN], a, b);
      x[g_mnN] = g_mnW;
      g_mnW += (int)a + (bit[j] == KN_ALLES ? 14 : 24);
      g_mnX[g_mnN] = g_mnW;
      g_mnB[g_mnN++] = bit[j];
     }
   const int w = g_mnW + 1, h = (int)b + 9;
   g_mnH = h;
   uint px[];
   ArrayResize(px, w * h);
   ArrayInitialize(px, Argb(C'22,25,35'));
   const uint rand = Argb(C'70,76,96');
   for(int q = 0; q < w; q++) { px[q] = rand; px[(h - 1) * w + q] = rand; }
   for(int y = 0; y < h; y++)
     {
      px[y * w] = rand;
      for(int j = 0; j < g_mnN; j++)
         px[y * w + g_mnX[j]] = rand;
     }
   for(int j = 0; j < g_mnN; j++)
     {
      const bool an = (g_klein & g_mnB[j]) == 0, punkt = (g_mnB[j] != KN_ALLES);
      if(punkt)
         for(int yy = -3; yy <= 3; yy++)
            for(int xx = -3; xx <= 3; xx++)
               if(xx * xx + yy * yy <= 10)
                  px[(h / 2 + yy) * w + x[j] + 10 + xx] = Argb(an ? C'60,200,130' : C'90,94,106');
      TextOut(t[j], x[j] + (punkt ? 18 : 7), h / 2, TA_LEFT | TA_VCENTER, px, w, h, Argb(an || weg ? clrWhite : C'120,123,134'), COLOR_FORMAT_ARGB_NORMALIZE);
     }
   if(!Res(ResName("M"), px, w, h))
      return;
   ObjectCreate(0, o, OBJ_BITMAP_LABEL, 0, 0, 0);
   ObjectSetString(0, o, OBJPROP_BMPFILE, ResName("M"));
   ObjectSetInteger(0, o, OBJPROP_ZORDER, 10);
   ObjectSetString(0, o, OBJPROP_TOOLTIP, weg ? "Klicken, um alles wieder zu zeigen" : "Klicken zum Aus- und Einblenden (Alarme laufen weiter)");
   Fest(o);
   MenuePlatz();
  }

void MenuePlatz()                                         // liegt in der Ecke schon eine Tabelle, dann darüber oder darunter
  {
   const string o = g_pre + "M";
   const int cw = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS), ch = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS), sp = (int)InpMnPos % 3;
   int d = 0;
   if(!Aus(0) && InpTaShow && InpTaPos == InpMnPos) d += g_t1.h + 6;
   if(!Aus(0) && InpBtShow && InpBtPos == InpMnPos) d += g_t2.h + 6;
   ObjectSetInteger(0, o, OBJPROP_XDISTANCE, sp == 0 ? 8 : sp == 1 ? (cw - g_mnW) / 2 : cw - g_mnW - 9);
   ObjectSetInteger(0, o, OBJPROP_YDISTANCE, InpMnPos >= POS_UL ? ch - g_mnH - 8 - d : 24 + d);
  }

//+------------------------------------------------------------------+
//| Zeichnen: Ablauf                                                 |
//+------------------------------------------------------------------+
string g_linAlt = "";
void Zeichnen()
  {
   g_neu = false;
   Aktuell();
   Linien();
   g_linAlt = LinMerk();
   Boxen();
   ObjectsDeleteAll(0, g_pre + "T");                     // Tabellen und Countdown müssen über den Boxen liegen
   ObjectDelete(0, g_pre + "U");
   for(int p = 0; p < 2; p++)
      PlotIndexSetInteger(p, PLOT_DRAW_TYPE, InpMark && !Aus(KN_LIN) ? DRAW_ARROW : DRAW_NONE);
   g_taAlt = "";
   Countdown();
   TaTafel();
   BtTafel();
   Menue();
   ChartRedraw();
  }

void OnTimer()
  {
   if(g_warten && g_done >= 0 && g_o.n > 0 && g_htf.Load(1000, g_o.r[0].time))
     {
      g_warten = false;
      Nachholen();
      if(g_draw)
         Zeichnen();
     }
   if(!g_draw || g_done < 0)
      return;
   Aktuell();
   if(LinMerk() != g_linAlt)                             // eine Linie ist gerade gebrochen oder dazugekommen
     {
      Zeichnen();
      return;
     }
   Laufend();
   Countdown();
   TaTafel();
   ChartRedraw();
  }

void Merken() { GlobalVariableSet("TSR2." + IntegerToString(ChartID()), g_klein); }

void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   if(!g_draw || g_done < 0)
      return;
   if(id == CHARTEVENT_CHART_CHANGE)
     {
      static color alt = clrNONE;
      static long zoom = -1;
      if(alt != Grund() || zoom != ChartGetInteger(0, CHART_SCALE))
        {
         alt = Grund();
         zoom = ChartGetInteger(0, CHART_SCALE);
         Zeichnen();
         return;
        }
      if(InpTaShow && !Aus(0)) g_t1.Platz(InpTaPos);
      if(InpBtShow && !Aus(0)) g_t2.Platz(InpBtPos);
      if(InpMenue) MenuePlatz();
      Countdown();
      ChartRedraw();
     }
   if(id != CHARTEVENT_OBJECT_CLICK || StringFind(sparam, g_pre) != 0)
      return;
   const string was = StringSubstr(sparam, StringLen(g_pre));
   const int x = (int)lparam - (int)ObjectGetInteger(0, sparam, OBJPROP_XDISTANCE), y = (int)dparam - (int)ObjectGetInteger(0, sparam, OBJPROP_YDISTANCE);
   if(was == "M")                                         // Knopfleiste
     {
      for(int j = 0; j < g_mnN; j++)
         if(x < g_mnX[j] || j == g_mnN - 1)
           {
            g_klein ^= g_mnB[j];
            break;
           }
      Merken();
      Zeichnen();
      return;
     }
   if(StringFind(was, "PS") == 0 && InpKlick != KL_AUS)   // Signal: Box öffnen oder schließen
     {
      const int s = (int)StringToInteger(StringSubstr(was, 2)), q = (s < ArraySize(g_sg)) ? g_sg[s].tr : -1;
      if(q < 0 || (q == ArraySize(g_tr) - 1 && InpBoxArt != BOX_LABELS && !Aus(KN_BOX)))
         return;
      const bool auf = Offen(q);
      if(auf)
        {
         for(int j = ArraySize(g_auf) - 1; j >= 0; j--)
            if(g_auf[j] == q)
               ArrayRemove(g_auf, j, 1);
        }
      else
        {
         if(InpKlick == KL_EINE)
            ArrayResize(g_auf, 0);
         const int n = ArraySize(g_auf);
         ArrayResize(g_auf, n + 1);
         g_auf[n] = q;
        }
      Zeichnen();
      return;
     }
   if(StringFind(was, "T") != 0)
      return;
   const int nr = (int)StringToInteger(StringSubstr(was, 1));
   const int kx = (nr == 1) ? g_t1.kx : g_t2.kx, kg = (nr == 1) ? g_t1.kg : g_t2.kg;
   if(!(g_klein & nr) && (x < kx - 3 || y > kg + 8))     // offen: nur der Knopf; minimiert: die ganze Leiste
      return;
   g_klein ^= nr;
   Merken();
   Zeichnen();
  }
//+------------------------------------------------------------------+
