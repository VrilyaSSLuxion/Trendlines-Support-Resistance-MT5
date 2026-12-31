//+------------------------------------------------------------------+
//| TSR-EA-V1.mq5 – handelt die Signale von TSR-V2
//+------------------------------------------------------------------+
// NUR DEMO: Auf einem echten Konto handelt dieser EA nicht. Das ist fest eingebaut und keine Einstellung.
//
// Ablauf: Eine Kerze schließt mit einem Signal -> Einstieg zur Eröffnung der nächsten Kerze, Stop-Loss vom Indikator.
//   Ausstieg wählbar: festes Ziel, Gegensignal oder nächste Zone. Der Stop liegt immer beim Broker.
//   Immer nur eine Position je Symbol und Magic. Kein Nachkaufen, kein Martingale.
// Der Indikator TSR-V2 steckt schon in der EX5-Datei. Mit "Anzeige" erscheint er im Chart.
//   Seine Boxen sind die Rückrechnung ab Kerzeneröffnung. Echte Positionen können wegen Spread und Schutzregeln abweichen.
//
// Lizenz: Mozilla Public License 2.0 (https://mozilla.org/MPL/2.0/)
// Linien und Zonen nach "Trend Lines, Supports and Resistances" von ismailcarlik
//+------------------------------------------------------------------+
#property copyright   "VrilyaSS – Linien und Zonen nach ismailcarlik"
#property link        "https://github.com/VrilyaSSLuxion/Trendlines-Support-Resistance-MT5"
#property version     "1.00"
#property description "Handelt die Signale von TSR V2 mit Stop-Loss und Take-Profit"
#property description "Nur für Demo-Konten. Keine Anlageberatung. Lizenz: MPL 2.0"
#resource "\\Indicators\\TSR-V2.ex5"
#include <Trade\Trade.mqh>

enum ENUM_TSR_EXIT
  {
   AX_ZIEL = 0,         // Festes Ziel (RR)
   AX_GEGEN,            // Gegensignal
   AX_ZONE              // Nächste Zone (sonst festes Ziel)
  };
enum ENUM_TSR_SL
  {
   TL_SWING = 0,        // Swing-Hoch/Tief
   TL_ATR,              // ATR
   TL_KERZE,            // Hoch/Tief der Signalkerze
   TL_ZONE              // Hinter der Zone oder Linie
  };
enum ENUM_LOT
  {
   LOT_RISIKO = 0,      // Risiko in % vom Kapital
   LOT_FEST             // Feste Lotgröße
  };
enum ENUM_RICHTUNG
  {
   RI_BEIDE = 0,        // Long und Short
   RI_LONG,             // Nur Long
   RI_SHORT             // Nur Short
  };

input group "Handel (nur Demo-Konten)"
input ENUM_LOT         InpLotArt    = LOT_RISIKO;    // Positionsgröße
input double           InpRisiko    = 0.5;           // Risiko je Trade in % vom Kapital
input double           InpLots      = 0.01;          // Feste Lotgröße
input ENUM_TSR_EXIT    InpExit      = AX_ZIEL;       // Ausstieg
input double           InpRR        = 2.0;           // Festes Ziel in R
input double           InpBE        = 0.0;           // Stop auf Einstieg ab X R Gewinn (0 = aus)
input ENUM_RICHTUNG    InpRichtung  = RI_BEIDE;      // Richtung
input bool             InpGegen     = false;         // Festes Ziel und Zone: bei Gegensignal trotzdem schließen
input long             InpMagic     = 26123102;      // Magic (je Chart eine andere)
input group "Schutz"
input double           InpMaxSpread = 15.0;          // Spread höchstens in % vom Stop-Abstand (0 = aus)
input double           InpTagVerl   = 3.0;           // Tagesverlust in %, danach Pause bis morgen (0 = aus)
input int              InpVon       = 0;             // Einstiege ab Stunde (Serverzeit)
input int              InpBis       = 24;            // Einstiege bis Stunde (24 = ganzer Tag)
input int              InpSlippage  = 30;            // Abweichung beim Einstieg in Punkten
input group "Linien und Zonen (wie im Indikator)"
input int              InpLen       = 20;            // Pivot Länge
input int              InpTlPt      = 3;             // Trendlinien: so viele letzte Pivots prüfen
input int              InpTlMax     = 0;             // Trendlinien: erlaubte Verletzungen (Kerzen)
input int              InpTlEx      = 3;             // Trendlinien: letzte X Kerzen nicht mitzählen
input int              InpSrPt      = 3;             // Zonen: so viele prüfen
input int              InpSrMax     = 0;             // Zonen: erlaubte Verletzungen (Kerzen)
input int              InpSrEx      = 3;             // Zonen: letzte X Kerzen nicht mitzählen
input group "Signale"
input bool             InpSTl       = true;          // Trendlinien-Bruch
input bool             InpSSr       = true;          // Support/Resistance-Bruch
input bool             InpSAb       = false;         // Abprall an Zone oder Trendlinie
input bool             InpSFa       = false;         // Fehlausbruch an der Zone
input bool             InpSRe       = false;         // Bruch mit Retest der Zone
input int              InpReBars    = 30;            // Retest: höchstens X Kerzen nach dem Bruch
input group "Stop-Loss"
input ENUM_TSR_SL      InpSlArt     = TL_SWING;      // Stop-Loss Art
input int              InpSlSwing   = 10;            // Swing: Anzahl Kerzen (mit Signalkerze)
input double           InpSlPuffer  = 0.25;          // Puffer hinter dem Stop (x ATR 14, nicht bei Art ATR)
input double           InpSlMin     = 0.75;          // Stop mindestens so weit weg (x ATR 14, nicht bei Art ATR)
input double           InpSlAtr     = 2.0;           // ATR: Abstand (x ATR 14)
input double           InpZoneMin   = 1.0;           // Nächste Zone: mindestens so weit weg (R)
input group "Filter (ab Werk aus)"
input bool             InpF1        = false;         // Filter 1: höhere Zeitebene muss zustimmen (Kurs über/unter EMA 50)
input ENUM_TIMEFRAMES  InpF1TF      = PERIOD_CURRENT;// Filter 1: Zeitebene (aktuell = automatisch)
input double           InpF2        = 0.0;           // Filter 2: ADX mindestens (0 = aus)
input int              InpF3        = 0;             // Filter 3: Kurs auf der richtigen Seite der EMA mit Länge X (0 = aus)
input double           InpF4        = 0.0;           // Filter 4: Volumen mindestens x Durchschnitt aus 20 Kerzen (0 = aus)
input int              InpF5        = 0;             // Filter 5: Zone oder Linie mindestens X-mal berührt (0 = aus)
input group "Anzeige"
input bool             InpAnzeige   = true;          // Indikator im Chart zeigen
input bool             InpKnopf     = true;          // Knopf EIN/AUS und Statuszeile zeigen

CTrade   g_trade;
int      g_h = INVALID_HANDLE;
datetime g_bar = 0;            // Kerze, deren Einstieg schon bearbeitet ist
datetime g_pflege = 0;         // Kerze, in der das Gegensignal schon geprüft ist
bool     g_an = true;          // Knopf
bool     g_drin = false;       // Indikator in den Chart gelegt
string   g_status = "";
string   g_pre = "";
string   g_gv = "";

bool Demo()
  {
   return(MQLInfoInteger(MQL_TESTER) || AccountInfoInteger(ACCOUNT_TRADE_MODE) == ACCOUNT_TRADE_MODE_DEMO);
  }
bool Sichtbar() { return(!MQLInfoInteger(MQL_TESTER) || MQLInfoInteger(MQL_VISUAL_MODE)); }

//+------------------------------------------------------------------+
int OnInit()
  {
   if(InpLen < 1 || InpRR <= 0 || InpSlAtr <= 0 || InpSlSwing < 1 || (InpLotArt == LOT_RISIKO ? InpRisiko <= 0 || InpRisiko > 10 : InpLots <= 0) || InpVon < 0 || InpBis > 24)
     {
      Print("TSR EA: Bitte Pivot Länge, Ziel, Stop, Uhrzeit und Positionsgröße prüfen (Risiko über 0 und höchstens 10 %).");
      return(INIT_PARAMETERS_INCORRECT);
     }
   const bool zeig = InpAnzeige && Sichtbar();
// MT5 zählt jede Überschrift (input group) des Indikators als eigenen Text-Parameter mit
   g_h = iCustom(_Symbol, _Period, "::Indicators\\TSR-V2.ex5", !zeig, "", InpLen, false, "", true, InpTlPt, InpTlMax, InpTlEx, false, 2, true,
                 "", true, InpSrPt, InpSrMax, InpSrEx, true, "", C'41,98,255', C'255,82,82', 1,
                 "", InpSTl, InpSSr, InpSAb, InpSFa, InpSRe, InpReBars, InpRichtung,
                 "", InpExit, InpRR, InpSlArt, InpSlSwing, InpSlPuffer, InpSlMin, InpSlAtr, InpZoneMin, 1.0, 2.0, 3.0, true,
                 "", InpF1, InpF1TF, InpF2, InpF3, InpF4, InpF5, false, "", MQLInfoInteger(MQL_TESTER) ? 3000 : 20000);
   if(g_h == INVALID_HANDLE)
     {
      Print("TSR EA: Der Indikator lässt sich nicht laden, Fehler ", GetLastError());
      return(INIT_FAILED);
     }
   if(zeig)
      g_drin = ChartIndicatorAdd(0, 0, g_h);
   g_trade.SetExpertMagicNumber(InpMagic);
   g_trade.SetDeviationInPoints(InpSlippage);
   g_trade.SetTypeFillingBySymbol(_Symbol);
   g_bar = iTime(_Symbol, _Period, 0);                   // erst das nächste Signal handeln, kein altes nachholen
   g_pre = "TSREA_" + IntegerToString(InpMagic) + "_";
   g_gv  = "TSREA." + IntegerToString(ChartID()) + "." + IntegerToString(InpMagic);
   g_an  = MQLInfoInteger(MQL_TESTER) || !GlobalVariableCheck(g_gv) || GlobalVariableGet(g_gv) > 0;
   g_status = "wartet auf Signal";
   if(!Demo())
      Print("TSR EA: Echtes Konto erkannt. Dieser EA handelt nur auf Demo-Konten.");
   EventSetTimer(1);
   Anzeige();
   return(INIT_SUCCEEDED);
  }

void OnDeinit(const int reason)
  {
   EventKillTimer();
   ObjectsDeleteAll(0, g_pre);
   if(g_drin)
      ChartIndicatorDelete(0, 0, "TSR V2");
   if(g_h != INVALID_HANDLE)
      IndicatorRelease(g_h);
   if(reason == REASON_REMOVE)
      GlobalVariableDel(g_gv);
  }

//+------------------------------------------------------------------+
//| Position dieses EA suchen. fremd: andere Position auf dem Symbol |
//+------------------------------------------------------------------+
ulong Meine(bool &fremd)
  {
   fremd = false;
   ulong t = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      const ulong x = PositionGetTicket(i);
      if(x == 0 || PositionGetString(POSITION_SYMBOL) != _Symbol)
         continue;
      if(PositionGetInteger(POSITION_MAGIC) == InpMagic) t = x;
      else                                               fremd = true;
     }
   return(t);
  }

double TagErgebnis()                                      // geschlossene Trades von heute plus offene Position
  {
   const datetime jetzt = TimeCurrent();
   double z = 0;
   if(HistorySelect(jetzt - jetzt % 86400, jetzt + 60))
      for(int i = HistoryDealsTotal() - 1; i >= 0; i--)
        {
         const ulong d = HistoryDealGetTicket(i);
         if(HistoryDealGetInteger(d, DEAL_MAGIC) == InpMagic && HistoryDealGetString(d, DEAL_SYMBOL) == _Symbol)
            z += HistoryDealGetDouble(d, DEAL_PROFIT) + HistoryDealGetDouble(d, DEAL_SWAP) + HistoryDealGetDouble(d, DEAL_COMMISSION);
        }
   bool fremd;
   const ulong t = Meine(fremd);
   if(t > 0 && PositionSelectByTicket(t))
      z += PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP);
   return(z);
  }

double Lots(const ENUM_ORDER_TYPE typ, const double e, const double sl)
  {
   const double mi = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN), ma = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX), st = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   double l = InpLots;
   if(InpLotArt == LOT_RISIKO)
     {
      double v = 0;
      if(!OrderCalcProfit(typ, _Symbol, 1.0, e, sl, v) || v >= 0)
         return(0);
      l = MathMin(AccountInfoDouble(ACCOUNT_EQUITY), AccountInfoDouble(ACCOUNT_BALANCE)) * InpRisiko / 100 / -v;
     }
   if(st > 0)
      l = MathFloor(l / st + 1e-7) * st;                  // abrunden, damit das Risiko nie größer wird
   l = NormalizeDouble(MathMin(l, ma), 8);
   return(l < mi - 1e-9 ? 0 : l);
  }

void Melde(const string s)
  {
   if(s != g_status)
      Print("TSR EA: ", s);
   g_status = s;
  }

//+------------------------------------------------------------------+
//| Signal der letzten Kerze handeln. false = gleich noch einmal     |
//+------------------------------------------------------------------+
bool Signal()
  {
   if(BarsCalculated(g_h) < Bars(_Symbol, _Period))
      return(false);
   double a[1], b[1], s[1], h[1];
   if(CopyBuffer(g_h, 5, 1, 1, a) != 1 || CopyBuffer(g_h, 6, 1, 1, b) != 1 || CopyBuffer(g_h, 7, 1, 1, s) != 1)
      return(false);
   if(InpF1 && (CopyBuffer(g_h, 11, 1, 1, h) != 1 || h[0] == EMPTY_VALUE))
      return(false);                                      // höhere Zeitebene wird noch geladen
   const int dir = (a[0] == 1) ? 1 : (b[0] == 1) ? -1 : 0;
   if(dir == 0)
      return(true);
   const string na = (dir > 0) ? "BUY" : "SELL";
   bool fremd;
   const ulong t = Meine(fremd);
   if(t > 0)
      return(true);                                       // Position läuft noch (Gegensignale hat Pflege() schon geschlossen)
   if(fremd && AccountInfoInteger(ACCOUNT_MARGIN_MODE) != ACCOUNT_MARGIN_MODE_RETAIL_HEDGING)
     { Melde(na + " ausgelassen: andere Position auf diesem Symbol (Netting-Konto)"); return(true); }
   MqlDateTime d;
   TimeToStruct(TimeCurrent(), d);
   const bool zeit = (InpVon <= InpBis) ? (d.hour >= InpVon && d.hour < InpBis) : (d.hour >= InpVon || d.hour < InpBis);
   if(!zeit)
     { Melde(na + " ausgelassen: außerhalb der Handelszeit"); return(true); }
   if(InpTagVerl > 0 && TagErgebnis() <= -AccountInfoDouble(ACCOUNT_BALANCE) * InpTagVerl / 100)
     { Melde(na + " ausgelassen: Tagesverlust erreicht"); return(true); }

   MqlTick q;
   if(!SymbolInfoTick(_Symbol, q) || q.ask <= 0 || q.bid <= 0)
      return(false);
   const double ts = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE), g = (ts > 0) ? ts : _Point;
   const double e = (dir > 0) ? q.ask : q.bid, sl = NormalizeDouble(MathRound(s[0] / g) * g, _Digits), risk = (e - sl) * dir;
   double tp = (InpExit == AX_GEGEN) ? 0 : e + dir * InpRR * risk;
   if(InpExit == AX_ZONE)                                 // nächste Zone, wenn sie weit genug weg ist
     {
      double z[1];
      if(CopyBuffer(g_h, 12, 1, 1, z) != 1)
         return(false);
      if(z[0] != EMPTY_VALUE && (z[0] - e) * dir >= MathMax(_Point, 0.8 * InpZoneMin * risk))
         tp = z[0];
     }
   tp = NormalizeDouble(MathRound(tp / g) * g, _Digits);
   const double least = MathMax((double)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL) * _Point, _Point);
// Der Stop löst bei Long am Bid aus, bei Short am Ask
   if(((dir > 0) ? q.bid - sl : sl - q.ask) < least || (tp > 0 && MathAbs(tp - e) < least))
     { Melde(na + " ausgelassen: Stop zu nah am Kurs"); return(true); }
   if(InpMaxSpread > 0 && (q.ask - q.bid) > risk * InpMaxSpread / 100)
     { Melde(StringFormat("%s ausgelassen: Spread ist %.0f %% vom Stop-Abstand", na, 100 * (q.ask - q.bid) / risk)); return(true); }
   const ENUM_ORDER_TYPE typ = (dir > 0) ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
   const double l = Lots(typ, e, sl);
   if(l <= 0)
     { Melde(na + " ausgelassen: Schon die kleinste Lotgröße wäre mehr Risiko als eingestellt"); return(true); }
   double m = 0;
   if(!OrderCalcMargin(typ, _Symbol, l, e, m) || m > AccountInfoDouble(ACCOUNT_MARGIN_FREE))
     { Melde(na + " ausgelassen: zu wenig freie Margin"); return(true); }
   const bool ok = g_trade.PositionOpen(_Symbol, typ, l, e, sl, tp, "TSR EA");
   const uint rc = g_trade.ResultRetcode();
   if(ok && (rc == TRADE_RETCODE_DONE || rc == TRADE_RETCODE_PLACED || rc == TRADE_RETCODE_DONE_PARTIAL))
      Melde(StringFormat("%s %.2f Lot, SL %s", na, l, DoubleToString(sl, _Digits)) + (tp > 0 ? ", TP " + DoubleToString(tp, _Digits) : ""));
   else
     {
      Melde(na + " abgelehnt: " + g_trade.ResultRetcodeDescription());
      if(rc == TRADE_RETCODE_REQUOTE || rc == TRADE_RETCODE_PRICE_CHANGED || rc == TRADE_RETCODE_PRICE_OFF || rc == TRADE_RETCODE_MARKET_CLOSED)
         return(false);
     }
   return(true);
  }

//+------------------------------------------------------------------+
//| Offene Position: Gegensignal, einmal je Kerze                    |
//| false = gleich noch einmal versuchen                             |
//+------------------------------------------------------------------+
bool Pflege()
  {
   bool fremd;
   const ulong t = Meine(fremd);
   if(t == 0 || (InpExit != AX_GEGEN && !InpGegen))
      return(true);
   if(BarsCalculated(g_h) < Bars(_Symbol, _Period) || !PositionSelectByTicket(t))
      return(false);
   const int dir = (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY) ? 1 : -1;
//--- Gegensignal seit dem Einstieg? Schaut auch zurück, falls MT5 zwischendurch aus war
   const int seit = iBarShift(_Symbol, _Period, (datetime)PositionGetInteger(POSITION_TIME));
   if(seit > 0)
     {
      double a[];
      const int m = CopyBuffer(g_h, 10, 1, seit, a);
      if(m <= 0)
         return(false);
      for(int i = 0; i < m; i++)
         if(a[i] == -dir)
           {
            if(!g_trade.PositionClose(t))
              {
               Melde("Schließen bei Gegensignal fehlgeschlagen: " + g_trade.ResultRetcodeDescription());
               return(false);
              }
            Melde((dir > 0 ? "BUY" : "SELL") + " bei Gegensignal geschlossen");
            return(true);
           }
     }
   return(true);
  }

double StartRisiko(const ulong t)                          // Abstand vom Einstieg zum ersten Stop, aus dem Auftrag
  {
   static ulong fuer = 0;
   static double wert = 0;
   if(fuer == t)
      return(wert);
   if(!PositionSelectByTicket(t) || !HistorySelectByPosition(PositionGetInteger(POSITION_IDENTIFIER)))
      return(0);
   const double e = PositionGetDouble(POSITION_PRICE_OPEN);
   for(int i = 0; i < HistoryOrdersTotal(); i++)
     {
      const double sl = HistoryOrderGetDouble(HistoryOrderGetTicket(i), ORDER_SL);
      if(sl <= 0)
         continue;
      fuer = t;
      wert = MathAbs(e - sl);
      return(wert);
     }
   return(0);
  }

void Absichern()                                          // Stop auf Einstieg
  {
   if(InpBE <= 0)
      return;
   bool fremd;
   const ulong t = Meine(fremd);
   if(t == 0)
      return;
   const double r = StartRisiko(t);
   if(r <= 0 || !PositionSelectByTicket(t))
      return;
   const int dir = (PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY) ? 1 : -1;
   const double e = NormalizeDouble(PositionGetDouble(POSITION_PRICE_OPEN), _Digits), sl = PositionGetDouble(POSITION_SL), c = PositionGetDouble(POSITION_PRICE_CURRENT);
   if(sl <= 0 || (sl - e) * dir >= -_Point / 2)
      return;
   const double least = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL) * _Point;
   if((c - e) * dir >= InpBE * r && (c - e) * dir > least)
      g_trade.PositionModify(t, e, PositionGetDouble(POSITION_TP));
  }

void OnTick()
  {
   if(!Demo())
      return;
   Absichern();
   const datetime t = iTime(_Symbol, _Period, 0);
   if(t == 0)
      return;
// Ausstiege laufen auch bei ausgeschaltetem Knopf weiter, neue Einstiege nicht
   if(t != g_pflege && TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) && MQLInfoInteger(MQL_TRADE_ALLOWED))
     {
      static uint zuletzt = 0;                            // nach einem Fehler höchstens ein Versuch je Sekunde
      if(!MQLInfoInteger(MQL_TESTER) && zuletzt > 0 && GetTickCount() - zuletzt < 1000)
         return;
      if(!Pflege())
        {
         zuletzt = GetTickCount();
         return;
        }
      zuletzt = 0;
      g_pflege = t;
     }
   if(t == g_bar)
      return;
   if(!g_an || !TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) || !MQLInfoInteger(MQL_TRADE_ALLOWED))
     {
      g_bar = t;                                          // Signale in der Pause verfallen
      return;
     }
// Klappt der Einstieg nicht sofort (Requote, Markt noch zu, Indikator noch nicht fertig), höchstens zwei Minuten lang weiter versuchen, einmal je Sekunde
   static uint versuch = 0;
   if(!MQLInfoInteger(MQL_TESTER) && versuch > 0 && GetTickCount() - versuch < 1000)
      return;
   versuch = GetTickCount();
   if(Signal() || TimeCurrent() - t > 120)
     {
      g_bar = t;
      versuch = 0;
     }
  }

//+------------------------------------------------------------------+
//| Knopf und Statuszeile                                            |
//+------------------------------------------------------------------+
void Anzeige()
  {
   if(!InpKnopf || !Sichtbar())
      return;
   const string k = g_pre + "Knopf", s = g_pre + "Status";
   if(ObjectFind(0, k) < 0)
     {
      ObjectCreate(0, k, OBJ_BUTTON, 0, 0, 0);
      ObjectSetInteger(0, k, OBJPROP_CORNER, CORNER_RIGHT_UPPER);
      ObjectSetInteger(0, k, OBJPROP_XDISTANCE, 98);
      ObjectSetInteger(0, k, OBJPROP_YDISTANCE, 24);
      ObjectSetInteger(0, k, OBJPROP_XSIZE, 90);
      ObjectSetInteger(0, k, OBJPROP_YSIZE, 24);
      ObjectSetInteger(0, k, OBJPROP_FONTSIZE, 9);
      ObjectSetInteger(0, k, OBJPROP_COLOR, clrWhite);
      ObjectSetInteger(0, k, OBJPROP_HIDDEN, true);
      ObjectCreate(0, s, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(0, s, OBJPROP_CORNER, CORNER_RIGHT_UPPER);
      ObjectSetInteger(0, s, OBJPROP_ANCHOR, ANCHOR_RIGHT_UPPER);
      ObjectSetInteger(0, s, OBJPROP_XDISTANCE, 106);
      ObjectSetInteger(0, s, OBJPROP_YDISTANCE, 28);
      ObjectSetInteger(0, s, OBJPROP_FONTSIZE, 9);
      ObjectSetInteger(0, s, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, s, OBJPROP_SELECTABLE, false);
     }
   const color bg = (color)ChartGetInteger(0, CHART_COLOR_BACKGROUND);
   const bool frei = TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) && MQLInfoInteger(MQL_TRADE_ALLOWED);
   bool fremd;
   string z = g_status;
   const ulong t = Meine(fremd);
   if(t > 0 && PositionSelectByTicket(t))
      z = StringFormat("%s %.2f Lot, %+.2f %s", PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY ? "BUY" : "SELL", PositionGetDouble(POSITION_VOLUME), PositionGetDouble(POSITION_PROFIT), AccountInfoString(ACCOUNT_CURRENCY));
   if(!g_an)    z = "Pause: keine neuen Trades, Ausstiege laufen weiter";
   if(!frei)    z = "Algo-Handel ist in MT5 ausgeschaltet";
   if(!Demo())  z = "Echtes Konto: Dieser EA handelt nur auf Demo-Konten";
   const bool an = g_an && frei && Demo();
   ObjectSetString(0, k, OBJPROP_TEXT, g_an ? "EA: EIN" : "EA: AUS");
   ObjectSetInteger(0, k, OBJPROP_BGCOLOR, an ? C'19,130,60' : C'150,45,45');
   ObjectSetInteger(0, k, OBJPROP_STATE, false);
   ObjectSetString(0, s, OBJPROP_TEXT, z);
   ObjectSetInteger(0, s, OBJPROP_COLOR, (bg & 255) + ((bg >> 8) & 255) + ((bg >> 16) & 255) > 384 ? C'40,40,40' : clrWhite);
  }
void OnTimer()
  {
   Anzeige();
   ChartRedraw();
  }
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   if(id != CHARTEVENT_OBJECT_CLICK || sparam != g_pre + "Knopf")
      return;
   g_an = !g_an;
   GlobalVariableSet(g_gv, g_an ? 1 : 0);
   Anzeige();
   ChartRedraw();
  }
//+------------------------------------------------------------------+
