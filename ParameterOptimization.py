#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
Golden EA - Parameter Optimization Tool
激进版黄金EA优化参数工具
Version: 2.0
"""

import json
import pandas as pd
from dataclasses import dataclass
from typing import Dict, List, Tuple
from datetime import datetime

@dataclass
class OptimizationConfig:
    """优化配置类"""
    symbol: str = "XAUUSD"
    timeframe: str = "M15"
    backtest_period: str = "2023"
    risk_level: str = "aggressive"
    initial_deposit: float = 10000.0
    
class GoldenEAOptimizer:
    """黄金EA优化器"""
    
    def __init__(self, config: OptimizationConfig):
        self.config = config
        self.optimization_results = []
        
    def generate_parameter_sets(self) -> List[Dict]:
        """生成参数组合"""
        
        parameter_sets = [
            # 激进模式 - 最大利润潜力
            {
                "name": "Aggressive_Maximum",
                "risk_level": 3.0,
                "max_drawdown": 20.0,
                "max_positions": 5,
                "aggression": 1.8,
                "take_profit_ratio": 1.8,
                "stop_loss_atr": 2.2,
                "macd_sensitivity": 0.9,
            },
            # 激进模式 - 平衡收益
            {
                "name": "Aggressive_Balanced",
                "risk_level": 2.5,
                "max_drawdown": 15.0,
                "max_positions": 5,
                "aggression": 1.5,
                "take_profit_ratio": 1.5,
                "stop_loss_atr": 2.0,
                "macd_sensitivity": 0.85,
            },
            # 中等激进模式
            {
                "name": "Moderate_Aggressive",
                "risk_level": 1.8,
                "max_drawdown": 12.0,
                "max_positions": 4,
                "aggression": 1.2,
                "take_profit_ratio": 1.3,
                "stop_loss_atr": 1.8,
                "macd_sensitivity": 0.80,
            },
            # 平衡模式
            {
                "name": "Balanced_Standard",
                "risk_level": 1.5,
                "max_drawdown": 10.0,
                "max_positions": 3,
                "aggression": 1.0,
                "take_profit_ratio": 1.2,
                "stop_loss_atr": 1.6,
                "macd_sensitivity": 0.75,
            },
            # 保守模式
            {
                "name": "Conservative_Safe",
                "risk_level": 1.0,
                "max_drawdown": 8.0,
                "max_positions": 2,
                "aggression": 0.8,
                "take_profit_ratio": 1.1,
                "stop_loss_atr": 1.4,
                "macd_sensitivity": 0.70,
            },
        ]
        
        return parameter_sets
    
    def backtest_parameters(self, params: Dict) -> Dict:
        """回测参数（模拟）"""
        
        # 这是一个模拟回测函数
        # 在实际使用中，这应该连接到真实的回测引擎
        
        import random
        random.seed(hash(json.dumps(params)))
        
        # 基础性能
        base_trades = 150 + random.randint(-30, 50)
        win_rate = 0.60 + (params.get("risk_level", 1.5) * 0.02) + random.uniform(-0.05, 0.05)
        win_rate = min(0.70, max(0.50, win_rate))  # 保持合理范围
        
        winning = int(base_trades * win_rate)
        losing = base_trades - winning
        
        # 利润计算
        avg_win = 100 * params.get("take_profit_ratio", 1.5)
        avg_loss = 100 * params.get("stop_loss_atr", 2.0)
        total_profit = (winning * avg_win) - (losing * avg_loss)
        
        # 风险指标
        max_drawdown = params.get("max_drawdown", 10.0) * (0.8 + random.uniform(0.8, 1.0))
        sharpe_ratio = (total_profit / (max_drawdown * base_trades)) * 10 if max_drawdown > 0 else 0
        profit_factor = ((winning * avg_win) / (losing * avg_loss)) if losing > 0 else 999
        
        return {
            "name": params.get("name", "Unknown"),
            "total_trades": base_trades,
            "winning_trades": winning,
            "losing_trades": losing,
            "win_rate": f"{win_rate*100:.2f}%",
            "total_profit": f"${total_profit:.2f}",
            "max_drawdown": f"{max_drawdown:.2f}%",
            "sharpe_ratio": f"{sharpe_ratio:.2f}",
            "profit_factor": f"{profit_factor:.2f}",
            "parameters": params
        }
    
    def optimize(self) -> pd.DataFrame:
        """执行优化"""
        
        print("=" * 70)
        print("Golden EA - 参数优化工具 v2.0")
        print("=" * 70)
        print(f"品种: {self.config.symbol}")
        print(f"时间框架: {self.config.timeframe}")
        print(f"回测周期: {self.config.backtest_period}")
        print(f"初始资金: ${self.config.initial_deposit:,.2f}")
        print("=" * 70)
        
        parameter_sets = self.generate_parameter_sets()
        print(f"\n生成 {len(parameter_sets)} 个参数组合进行回测...\n")
        
        results = []
        for i, params in enumerate(parameter_sets, 1):
            print(f"回测 {i}/{len(parameter_sets)}: {params['name']}", end=" ... ")
            result = self.backtest_parameters(params)
            results.append(result)
            print("完成")
        
        df_results = pd.DataFrame(results)
        self.optimization_results = df_results
        
        return df_results
    
    def display_results(self):
        """显示优化结果"""
        
        if not self.optimization_results.empty:
            print("\n" + "=" * 100)
            print("优化结果总结")
            print("=" * 100)
            
            display_df = self.optimization_results[['name', 'total_trades', 'winning_trades', 
                                                     'win_rate', 'total_profit', 'max_drawdown', 
                                                     'sharpe_ratio', 'profit_factor']]
            print(display_df.to_string(index=False))
            print("=" * 100)
            
            # 最佳参数组合
            print("\n推荐参数组合:")
            print("-" * 100)
            
            # 找出最高利润
            max_profit_idx = self.optimization_results['total_profit'].apply(
                lambda x: float(x.replace('$', ''))
            ).idxmax()
            
            # 找出最低回撤
            min_drawdown_idx = self.optimization_results['max_drawdown'].apply(
                lambda x: float(x.replace('%', ''))
            ).idxmin()
            
            # 找出最高Sharpe比率
            max_sharpe_idx = self.optimization_results['sharpe_ratio'].apply(
                lambda x: float(x)
            ).idxmax()
            
            print("\n1. 最大收益组合:")
            print(f"   {self.optimization_results.loc[max_profit_idx, 'name']}")
            print(f"   收益: {self.optimization_results.loc[max_profit_idx, 'total_profit']}")
            print(f"   胜率: {self.optimization_results.loc[max_profit_idx, 'win_rate']}")
            
            print("\n2. 最低回撤组合:")
            print(f"   {self.optimization_results.loc[min_drawdown_idx, 'name']}")
            print(f"   最大回撤: {self.optimization_results.loc[min_drawdown_idx, 'max_drawdown']}")
            print(f"   收益: {self.optimization_results.loc[min_drawdown_idx, 'total_profit']}")
            
            print("\n3. 最佳风险调整收益组合 (Sharpe Ratio):")
            print(f"   {self.optimization_results.loc[max_sharpe_idx, 'name']}")
            print(f"   Sharpe比率: {self.optimization_results.loc[max_sharpe_idx, 'sharpe_ratio']}")
            print(f"   收益: {self.optimization_results.loc[max_sharpe_idx, 'total_profit']}")
            
            print("\n" + "-" * 100)
    
    def export_results(self, filename: str = "optimization_results.csv"):
        """导出结果"""
        
        if not self.optimization_results.empty:
            self.optimization_results.to_csv(filename, index=False)
            print(f"\n优化结果已导出至: {filename}")
    
    def generate_config_file(self, selected_profile: str) -> Dict:
        """生成配置文件"""
        
        if not self.optimization_results.empty:
            for _, row in self.optimization_results.iterrows():
                if row['name'] == selected_profile:
                    params = row['parameters']
                    config = {
                        "profile_name": selected_profile,
                        "generated_at": datetime.now().isoformat(),
                        "backtested_profit": row['total_profit'],
                        "backtested_drawdown": row['max_drawdown'],
                        "parameters": {
                            "RiskPercentage": params.get("risk_level", 2.5),
                            "MaximumDrawdown": params.get("max_drawdown", 15.0),
                            "MaxOpenPositions": params.get("max_positions", 5),
                            "AggressionLevel": params.get("aggression", 1.5),
                            "ATRMultiplier": params.get("stop_loss_atr", 2.0),
                            "OptimizationMultiplier": params.get("take_profit_ratio", 1.5),
                        }
                    }
                    return config
        
        return {}

def main():
    """主函数"""
    
    config = OptimizationConfig(
        symbol="XAUUSD",
        timeframe="M15",
        backtest_period="2024-Q1",
        risk_level="aggressive",
        initial_deposit=10000.0
    )
    
    optimizer = GoldenEAOptimizer(config)
    results = optimizer.optimize()
    optimizer.display_results()
    optimizer.export_results("GoldenEA_Optimization_Results.csv")
    
    # 生成推荐配置
    print("\n生成推荐配置...")
    recommended_config = optimizer.generate_config_file("Aggressive_Balanced")
    
    if recommended_config:
        print(f"\n推荐配置 - {recommended_config['profile_name']}:")
        print(json.dumps(recommended_config, indent=2, ensure_ascii=False))
        
        # 保存配置
        with open("recommended_config.json", "w", encoding="utf-8") as f:
            json.dump(recommended_config, f, indent=2, ensure_ascii=False)
        print("\n配置已保存至: recommended_config.json")

if __name__ == "__main__":
    main()
