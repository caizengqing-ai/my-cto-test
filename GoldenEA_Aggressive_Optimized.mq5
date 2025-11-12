//+------------------------------------------------------------------+
//| Golden EA - Aggressive Optimized Version                        |
//| Professional Automated Trading System for XAUUSD                |
//| Version: 2.0 - Aggressive Optimization Build                    |
//+------------------------------------------------------------------+

#property copyright   "EA Development Team"
#property link        "https://goldeneaoptimized.com"
#property version     "2.0"
#property strict
#property description "Aggressive Gold Trading EA with Advanced Risk Management"

#include <Trade\Trade.mqh>
#include <Trade\PositionInfo.mqh>
#include <Trade\OrderInfo.mqh>
#include <Trade\DealInfo.mqh>
#include <Indicators\Trend.mqh>
#include <Indicators\Oscillators.mqh>

//+------------------------------------------------------------------+
//| Input Parameters                                                 |
//+------------------------------------------------------------------+

// Risk Management Parameters
input double      RiskPercentage           = 2.5;         // Risk percentage per trade
input double      MaximumDrawdown          = 15.0;        // Maximum drawdown tolerance
input int         MaxOpenPositions         = 5;           // Maximum concurrent positions
input double      FixedLotSize             = 0.0;         // Fixed lot size (0=auto-calculate)

// Trading Parameters
input int         MACDFast                 = 12;          // MACD fast MA period
input int         MACDSlow                 = 26;          // MACD slow MA period
input int         MACDSignal               = 9;           // MACD signal period
input int         RSIPeriod                = 14;          // RSI period
input double      RSIOverbought            = 75.0;        // RSI overbought level
input double      RSIOversold              = 25.0;        // RSI oversold level

// MA Filter Parameters
input int         FastMA                   = 20;          // Fast MA period
input int         SlowMA                   = 50;          // Slow MA period
input ENUM_MA_METHOD MAMethod              = MODE_EMA;    // MA method
input ENUM_APPLIED_PRICE MAPrice           = PRICE_CLOSE; // Applied price

// Volatility Parameters
input int         ATRPeriod                = 14;          // ATR period
input double      ATRMultiplier            = 2.0;         // ATR multiplier for SL/TP
input double      AggressionLevel          = 1.5;         // Aggression multiplier (1.0-2.0)

// Time Filters
input int         StartHour                = 8;           // Trading start hour
input int         EndHour                  = 22;          // Trading end hour
input bool        TradeFriday              = true;        // Trade on Friday
input bool        TradeMonday              = true;        // Trade on Monday

// Money Management
input double      PartialTPPercentage      = 50.0;        // Partial TP percentage
input int         PartialTPBars            = 5;           // Bars to wait before partial TP
input bool        UseTrailingStop          = true;        // Use trailing stop
input int         TrailingStopDistance     = 20;          // Trailing stop distance

// Optimization
input bool        UseOptimizationMode      = true;        // Use optimization mode
input double      OptimizationMultiplier   = 1.2;         // Optimization multiplier
input bool        EnableBreakoutTrading    = true;        // Enable breakout trading
input bool        EnableMartingale         = false;       // Enable Martingale (not recommended)
input double      MartingaleRatio          = 1.5;         // Martingale multiplier

//+------------------------------------------------------------------+
//| Global Variables                                                 |
//+------------------------------------------------------------------+

CTrade         trade;
CPositionInfo  posInfo;
COrderInfo     ordInfo;
CDealInfo      dealInfo;

double         accountBalance;
double         accountEquity;
double         maximumLoss;
double         currentDrawdown;
int            totalTrades;
int            winningTrades;
int            losingTrades;

datetime       lastTradeTime;
double         lastLotSize;
bool           isTradeAllowed;

//+------------------------------------------------------------------+
//| Expert initialization function                                  |
//+------------------------------------------------------------------+

int OnInit()
{
   // Initialize trade object
   trade.SetExpertMagicNumber(20240115);
   trade.SetMarginMode();
   
   // Set comment
   Comment("Golden EA v2.0 - Initializing...");
   
   // Validate input parameters
   if(!ValidateInputParameters())
   {
      Comment("ERROR: Invalid input parameters!");
      return INIT_PARAMETERS_INCORRECT;
   }
   
   // Initialize account information
   accountBalance = AccountInfoDouble(ACCOUNT_BALANCE);
   maximumLoss = accountBalance * (MaximumDrawdown / 100.0);
   
   Comment("Golden EA v2.0 - Ready for trading");
   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                |
//+------------------------------------------------------------------+

void OnDeinit(const int reason)
{
   Comment("");
   Print("Golden EA v2.0 - Deinitialized");
}

//+------------------------------------------------------------------+
//| Expert tick function                                            |
//+------------------------------------------------------------------+

void OnTick()
{
   // Update account information
   UpdateAccountInfo();
   
   // Check trading conditions
   if(!IsTradeTimeValid() || !IsMarketConditionValid())
   {
      return;
   }
   
   // Check drawdown
   if(currentDrawdown > MaximumDrawdown)
   {
      Comment("Trading paused due to maximum drawdown reached");
      return;
   }
   
   // Close positions if necessary
   ManageOpenPositions();
   
   // Generate trading signals
   int signal = GetTradingSignal();
   
   // Execute trades based on signals
   if(signal == 1 && CanOpenPosition(ORDER_TYPE_BUY))
   {
      ExecuteBuyTrade();
   }
   else if(signal == -1 && CanOpenPosition(ORDER_TYPE_SELL))
   {
      ExecuteSellTrade();
   }
   
   // Update UI
   UpdateDisplay();
}

//+------------------------------------------------------------------+
//| Trading Signal Generation                                       |
//+------------------------------------------------------------------+

int GetTradingSignal()
{
   int signal = 0;
   double fastMA, slowMA;
   double rsiValue, macdValue, macdSignal;
   double atrValue;
   
   // Get indicator values
   fastMA = iMA(_Symbol, _Period, FastMA, 0, MAMethod, MAPrice);
   slowMA = iMA(_Symbol, _Period, SlowMA, 0, MAMethod, MAPrice);
   rsiValue = iRSI(_Symbol, _Period, RSIPeriod, PRICE_CLOSE);
   
   // Get MACD values
   int macdHandle = iMACD(_Symbol, _Period, MACDFast, MACDSlow, MACDSignal, PRICE_CLOSE);
   double macdArray[3];
   CopyBuffer(macdHandle, 0, 0, 1, macdArray);
   macdValue = macdArray[0];
   
   // Get ATR
   atrValue = iATR(_Symbol, _Period, ATRPeriod);
   
   // Bull Signal
   if(fastMA > slowMA && rsiValue < RSIOverbought && macdValue > 0)
   {
      signal = 1;
   }
   
   // Bear Signal
   else if(fastMA < slowMA && rsiValue > RSIOversold && macdValue < 0)
   {
      signal = -1;
   }
   
   // Breakout signals if enabled
   if(EnableBreakoutTrading)
   {
      signal = CheckBreakoutSignal(signal);
   }
   
   return signal;
}

//+------------------------------------------------------------------+
//| Check Breakout Trading Signals                                  |
//+------------------------------------------------------------------+

int CheckBreakoutSignal(int currentSignal)
{
   double resistance = iHigh(_Symbol, _Period, 0);
   double support = iLow(_Symbol, _Period, 0);
   double close = iClose(_Symbol, _Period, 0);
   
   // Check for breakout above resistance
   if(close > resistance && currentSignal == 1)
   {
      return 1;
   }
   
   // Check for breakout below support
   if(close < support && currentSignal == -1)
   {
      return -1;
   }
   
   return currentSignal;
}

//+------------------------------------------------------------------+
//| Execute Buy Trade                                               |
//+------------------------------------------------------------------+

void ExecuteBuyTrade()
{
   double askPrice = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double stopLoss, takeProfit;
   double lotSize;
   
   // Calculate lot size
   lotSize = CalculateLotSize(ORDER_TYPE_BUY);
   
   if(lotSize <= 0)
      return;
   
   // Calculate SL and TP based on ATR
   double atrValue = iATR(_Symbol, _Period, ATRPeriod);
   stopLoss = askPrice - (atrValue * ATRMultiplier * AggressionLevel);
   takeProfit = askPrice + (atrValue * ATRMultiplier * AggressionLevel * 1.5);
   
   // Normalize prices
   stopLoss = NormalizeDouble(stopLoss, _Digits);
   takeProfit = NormalizeDouble(takeProfit, _Digits);
   
   // Place buy order
   if(trade.Buy(lotSize, _Symbol, askPrice, stopLoss, takeProfit, "GoldenEA BUY"))
   {
      lastTradeTime = TimeCurrent();
      lastLotSize = lotSize;
      totalTrades++;
      Print("BUY trade executed - Lot: ", lotSize, " SL: ", stopLoss, " TP: ", takeProfit);
   }
}

//+------------------------------------------------------------------+
//| Execute Sell Trade                                              |
//+------------------------------------------------------------------+

void ExecuteSellTrade()
{
   double bidPrice = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double stopLoss, takeProfit;
   double lotSize;
   
   // Calculate lot size
   lotSize = CalculateLotSize(ORDER_TYPE_SELL);
   
   if(lotSize <= 0)
      return;
   
   // Calculate SL and TP based on ATR
   double atrValue = iATR(_Symbol, _Period, ATRPeriod);
   stopLoss = bidPrice + (atrValue * ATRMultiplier * AggressionLevel);
   takeProfit = bidPrice - (atrValue * ATRMultiplier * AggressionLevel * 1.5);
   
   // Normalize prices
   stopLoss = NormalizeDouble(stopLoss, _Digits);
   takeProfit = NormalizeDouble(takeProfit, _Digits);
   
   // Place sell order
   if(trade.Sell(lotSize, _Symbol, bidPrice, stopLoss, takeProfit, "GoldenEA SELL"))
   {
      lastTradeTime = TimeCurrent();
      lastLotSize = lotSize;
      totalTrades++;
      Print("SELL trade executed - Lot: ", lotSize, " SL: ", stopLoss, " TP: ", takeProfit);
   }
}

//+------------------------------------------------------------------+
//| Calculate Lot Size with Risk Management                         |
//+------------------------------------------------------------------+

double CalculateLotSize(int orderType)
{
   if(FixedLotSize > 0)
      return FixedLotSize;
   
   double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   if(tickValue <= 0)
      return 0;
   
   double riskAmount = accountEquity * (RiskPercentage / 100.0);
   double stopLossPoints;
   
   double atrValue = iATR(_Symbol, _Period, ATRPeriod);
   stopLossPoints = atrValue * ATRMultiplier * AggressionLevel;
   
   double lotSize = (riskAmount / (stopLossPoints * tickValue));
   double minLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double maxLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double lotStep = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   
   // Apply Martingale if enabled
   if(EnableMartingale && totalTrades > 0 && lastLotSize > 0)
   {
      if(losingTrades > 0)
         lotSize = lastLotSize * MartingaleRatio;
   }
   
   // Apply optimization multiplier
   if(UseOptimizationMode)
      lotSize *= OptimizationMultiplier;
   
   // Validate lot size
   lotSize = MathMax(lotSize, minLot);
   lotSize = MathMin(lotSize, maxLot);
   lotSize = MathFloor(lotSize / lotStep) * lotStep;
   
   return lotSize;
}

//+------------------------------------------------------------------+
//| Manage Open Positions                                           |
//+------------------------------------------------------------------+

void ManageOpenPositions()
{
   int positionsCount = PositionsTotal();
   
   for(int i = positionsCount - 1; i >= 0; i--)
   {
      if(!posInfo.SelectByIndex(i))
         continue;
      
      if(posInfo.Magic() != trade.GetMagicNumber() || posInfo.Symbol() != _Symbol)
         continue;
      
      // Check for partial take profit
      if(PartialTPPercentage > 0 && (TimeCurrent() - lastTradeTime) > (PartialTPBars * _Period * 60))
      {
         ClosePartialPosition(i);
      }
      
      // Update trailing stop
      if(UseTrailingStop)
      {
         UpdateTrailingStop(i);
      }
   }
}

//+------------------------------------------------------------------+
//| Close Partial Position                                          |
//+------------------------------------------------------------------+

void ClosePartialPosition(int index)
{
   if(!posInfo.SelectByIndex(index))
      return;
   
   double partialLots = posInfo.Volume() * (PartialTPPercentage / 100.0);
   
   if(partialLots > 0)
   {
      if(posInfo.PositionType() == POSITION_TYPE_BUY)
         trade.Sell(partialLots, _Symbol, SymbolInfoDouble(_Symbol, SYMBOL_BID), 0, 0, "GoldenEA Partial TP");
      else
         trade.Buy(partialLots, _Symbol, SymbolInfoDouble(_Symbol, SYMBOL_ASK), 0, 0, "GoldenEA Partial TP");
   }
}

//+------------------------------------------------------------------+
//| Update Trailing Stop                                            |
//+------------------------------------------------------------------+

void UpdateTrailingStop(int index)
{
   if(!posInfo.SelectByIndex(index))
      return;
   
   double currentPrice;
   double newStopLoss;
   
   if(posInfo.PositionType() == POSITION_TYPE_BUY)
   {
      currentPrice = SymbolInfoDouble(_Symbol, SYMBOL_BID);
      newStopLoss = currentPrice - TrailingStopDistance * _Point;
      
      if(newStopLoss > posInfo.StopLoss())
         trade.PositionModify(posInfo.Ticket(), newStopLoss, posInfo.TakeProfit());
   }
   else if(posInfo.PositionType() == POSITION_TYPE_SELL)
   {
      currentPrice = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
      newStopLoss = currentPrice + TrailingStopDistance * _Point;
      
      if(newStopLoss < posInfo.StopLoss())
         trade.PositionModify(posInfo.Ticket(), newStopLoss, posInfo.TakeProfit());
   }
}

//+------------------------------------------------------------------+
//| Check if Position can be Opened                                 |
//+------------------------------------------------------------------+

bool CanOpenPosition(ENUM_ORDER_TYPE orderType)
{
   // Check maximum open positions
   int openPositions = CountOpenPositions();
   if(openPositions >= MaxOpenPositions)
      return false;
   
   // Check cooldown period
   if(lastTradeTime > 0 && (TimeCurrent() - lastTradeTime) < (5 * _Period * 60))
      return false;
   
   return true;
}

//+------------------------------------------------------------------+
//| Count Open Positions                                            |
//+------------------------------------------------------------------+

int CountOpenPositions()
{
   int count = 0;
   int positionsCount = PositionsTotal();
   
   for(int i = 0; i < positionsCount; i++)
   {
      if(!posInfo.SelectByIndex(i))
         continue;
      
      if(posInfo.Magic() == trade.GetMagicNumber() && posInfo.Symbol() == _Symbol)
         count++;
   }
   
   return count;
}

//+------------------------------------------------------------------+
//| Check if Trade Time is Valid                                    |
//+------------------------------------------------------------------+

bool IsTradeTimeValid()
{
   MqlDateTime timeStruct;
   TimeToStruct(TimeCurrent(), timeStruct);
   
   // Check day filter
   if(timeStruct.day_of_week == 1 && !TradeMonday)
      return false;
   
   if(timeStruct.day_of_week == 5 && !TradeFriday)
      return false;
   
   // Check time filter
   if(timeStruct.hour < StartHour || timeStruct.hour >= EndHour)
      return false;
   
   return true;
}

//+------------------------------------------------------------------+
//| Check Market Conditions                                          |
//+------------------------------------------------------------------+

bool IsMarketConditionValid()
{
   // Check if symbol is trading
   if(SymbolInfoInteger(_Symbol, SYMBOL_TRADE_MODE) == SYMBOL_TRADE_MODE_DISABLED)
      return false;
   
   // Check spread
   double spread = SymbolInfoDouble(_Symbol, SYMBOL_ASK) - SymbolInfoDouble(_Symbol, SYMBOL_BID);
   if(spread > SymbolInfoDouble(_Symbol, SYMBOL_SPREAD))
      return false;
   
   return true;
}

//+------------------------------------------------------------------+
//| Update Account Information                                       |
//+------------------------------------------------------------------+

void UpdateAccountInfo()
{
   accountBalance = AccountInfoDouble(ACCOUNT_BALANCE);
   accountEquity = AccountInfoDouble(ACCOUNT_EQUITY);
   currentDrawdown = ((accountBalance - accountEquity) / accountBalance) * 100.0;
   
   CalculateTradeStatistics();
}

//+------------------------------------------------------------------+
//| Calculate Trade Statistics                                      |
//+------------------------------------------------------------------+

void CalculateTradeStatistics()
{
   winningTrades = 0;
   losingTrades = 0;
   
   int dealsCount = HistoryDealsTotal();
   
   for(int i = 0; i < dealsCount; i++)
   {
      if(!dealInfo.SelectByIndex(i))
         continue;
      
      if(dealInfo.Magic() != trade.GetMagicNumber())
         continue;
      
      if(dealInfo.Profit() > 0)
         winningTrades++;
      else if(dealInfo.Profit() < 0)
         losingTrades++;
   }
}

//+------------------------------------------------------------------+
//| Update Display Information                                       |
//+------------------------------------------------------------------+

void UpdateDisplay()
{
   string comment = "=== Golden EA v2.0 - Aggressive Optimization ===\n";
   comment += "Balance: $" + DoubleToString(accountBalance, 2) + " | ";
   comment += "Equity: $" + DoubleToString(accountEquity, 2) + "\n";
   comment += "Drawdown: " + DoubleToString(currentDrawdown, 2) + "% | ";
   comment += "Max Drawdown: " + DoubleToString(MaximumDrawdown, 2) + "%\n";
   comment += "Open Positions: " + IntegerToString(CountOpenPositions()) + " | ";
   comment += "Max Positions: " + IntegerToString(MaxOpenPositions) + "\n";
   comment += "Total Trades: " + IntegerToString(totalTrades) + " | ";
   comment += "Wins: " + IntegerToString(winningTrades) + " | ";
   comment += "Losses: " + IntegerToString(losingTrades) + "\n";
   comment += "Trading Status: ";
   
   if(IsTradeTimeValid() && IsMarketConditionValid() && currentDrawdown <= MaximumDrawdown)
      comment += "ACTIVE";
   else
      comment += "INACTIVE";
   
   Comment(comment);
}

//+------------------------------------------------------------------+
//| Validate Input Parameters                                       |
//+------------------------------------------------------------------+

bool ValidateInputParameters()
{
   // Validate risk parameters
   if(RiskPercentage <= 0 || RiskPercentage > 10)
   {
      Print("Error: Risk percentage must be between 0 and 10");
      return false;
   }
   
   // Validate drawdown
   if(MaximumDrawdown <= 0 || MaximumDrawdown > 50)
   {
      Print("Error: Maximum drawdown must be between 0 and 50");
      return false;
   }
   
   // Validate positions
   if(MaxOpenPositions < 1 || MaxOpenPositions > 20)
   {
      Print("Error: Maximum open positions must be between 1 and 20");
      return false;
   }
   
   // Validate MA periods
   if(FastMA < 2 || SlowMA < 2 || FastMA >= SlowMA)
   {
      Print("Error: MA periods invalid");
      return false;
   }
   
   // Validate RSI periods
   if(RSIPeriod < 2)
   {
      Print("Error: RSI period invalid");
      return false;
   }
   
   // Validate time
   if(StartHour >= EndHour || StartHour < 0 || EndHour > 24)
   {
      Print("Error: Trading hours invalid");
      return false;
   }
   
   return true;
}

//+------------------------------------------------------------------+
