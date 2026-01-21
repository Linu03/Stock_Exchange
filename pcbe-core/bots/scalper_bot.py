#!/usr/bin/env python3
"""
AI Market Maker Bots with Reinforcement Learning
Uses Q-Learning to learn optimal trading strategies.
"""

import os
import random
import time
import threading
import requests
import json
import numpy as np
from datetime import datetime
from collections import deque

API_URL = os.getenv("API_URL", "http://nginx:80/api")
BOT_COUNT = int(os.getenv("BOT_COUNT", "3"))

# Market configuration
TICKERS = ["AAPL", "GOOGL", "MSFT", "AMZN", "TSLA"]
BASE_PRICES = {"AAPL": 150.0, "GOOGL": 145.0, "MSFT": 385.0, "AMZN": 180.0, "TSLA": 250.0}


class QLearningTrader:
    """
    Reinforcement Learning Trading Bot using Q-Learning.
    
    State: (price_trend, spread_level, inventory_level)
    Actions: BUY, SELL, HOLD, BUY_AGGRESSIVE, SELL_AGGRESSIVE
    Reward: Profit from trades
    """
    
    ACTIONS = ["BUY", "SELL", "HOLD", "BUY_AGG", "SELL_AGG"]
    
    def __init__(self, bot_id: int):
        self.bot_id = bot_id
        self.name = f"Bot-RL-{bot_id}"
        self.running = True
        
        # Q-Learning parameters
        self.alpha = 0.1      # Learning rate
        self.gamma = 0.95     # Discount factor
        self.epsilon = 0.3    # Exploration rate (starts high, decays)
        self.epsilon_decay = 0.995
        self.epsilon_min = 0.05
        
        # Q-table: state -> action values
        # State space: 5 price trends x 3 spread levels x 3 inventory levels = 45 states
        self.q_table = np.zeros((5, 3, 3, len(self.ACTIONS)))
        
        # Trading state per ticker
        self.inventory = {ticker: 0 for ticker in TICKERS}
        self.avg_buy_price = {ticker: 0.0 for ticker in TICKERS}
        self.price_history = {ticker: deque(maxlen=20) for ticker in TICKERS}
        self.last_prices = {ticker: BASE_PRICES[ticker] for ticker in TICKERS}
        
        # Performance tracking
        self.total_profit = 0.0
        self.trades_count = 0
        self.successful_trades = 0
        self.orders_placed = 0
        
        # Load Q-table if exists
        self.load_q_table()
        
    def get_state(self, ticker: str) -> tuple:
        """Convert market conditions to discrete state."""
        # Price trend (0-4): strong down, down, neutral, up, strong up
        prices = list(self.price_history[ticker])
        if len(prices) < 5:
            trend = 2  # neutral
        else:
            recent = np.mean(prices[-3:])
            older = np.mean(prices[-6:-3]) if len(prices) >= 6 else prices[0]
            change_pct = (recent - older) / older * 100 if older > 0 else 0
            
            if change_pct < -1.0:
                trend = 0  # strong down
            elif change_pct < -0.3:
                trend = 1  # down
            elif change_pct < 0.3:
                trend = 2  # neutral
            elif change_pct < 1.0:
                trend = 3  # up
            else:
                trend = 4  # strong up
        
        # Spread level (0-2): based on current volatility
        if len(prices) >= 5:
            volatility = np.std(prices[-5:]) / np.mean(prices[-5:]) * 100
            spread_level = 0 if volatility < 0.3 else (1 if volatility < 0.8 else 2)
        else:
            spread_level = 1
        
        # Inventory level (0-2): short, neutral, long
        inv = self.inventory[ticker]
        inv_level = 0 if inv < -50 else (1 if inv <= 50 else 2)
        
        return (trend, spread_level, inv_level)
    
    def choose_action(self, state: tuple) -> int:
        """Epsilon-greedy action selection."""
        if random.random() < self.epsilon:
            return random.randint(0, len(self.ACTIONS) - 1)
        return int(np.argmax(self.q_table[state]))
    
    def update_q_value(self, state: tuple, action: int, reward: float, next_state: tuple):
        """Q-Learning update rule."""
        current_q = self.q_table[state][action]
        max_next_q = np.max(self.q_table[next_state])
        new_q = current_q + self.alpha * (reward + self.gamma * max_next_q - current_q)
        self.q_table[state][action] = new_q
        
        # Decay epsilon
        self.epsilon = max(self.epsilon_min, self.epsilon * self.epsilon_decay)
    
    def simulate_price(self, ticker: str) -> float:
        """Simulate market price with realistic movement."""
        current = self.last_prices[ticker]
        # Random walk with mean reversion
        volatility = 0.002  # 0.2% per step
        change = random.gauss(0, current * volatility)
        mean_reversion = (BASE_PRICES[ticker] - current) * 0.01
        new_price = current + change + mean_reversion
        new_price = max(new_price, BASE_PRICES[ticker] * 0.8)  # Floor
        new_price = min(new_price, BASE_PRICES[ticker] * 1.2)  # Ceiling
        self.last_prices[ticker] = round(new_price, 2)
        self.price_history[ticker].append(new_price)
        return new_price
    
    def execute_action(self, ticker: str, action: int, market_price: float) -> float:
        """Execute trading action and return reward."""
        action_name = self.ACTIONS[action]
        reward = 0.0
        
        if action_name == "HOLD":
            # Small negative reward for holding (opportunity cost)
            reward = -0.01
            return reward
        
        # Determine order parameters
        if action_name == "BUY":
            order_type = "BUY"
            price = round(market_price - random.uniform(0.1, 0.5), 2)
            quantity = random.randint(10, 30)
        elif action_name == "BUY_AGG":
            order_type = "BUY"
            price = round(market_price + random.uniform(0.0, 0.2), 2)  # Above market for quick fill
            quantity = random.randint(30, 60)
        elif action_name == "SELL":
            order_type = "SELL"
            price = round(market_price + random.uniform(0.1, 0.5), 2)
            quantity = random.randint(10, 30)
        elif action_name == "SELL_AGG":
            order_type = "SELL"
            price = round(market_price - random.uniform(0.0, 0.2), 2)  # Below market for quick fill
            quantity = random.randint(30, 60)
        else:
            return reward
        
        # Place order
        success = self.place_order(order_type, ticker, quantity, price)
        
        if success:
            # Update inventory tracking
            if order_type == "BUY":
                old_inv = self.inventory[ticker]
                old_avg = self.avg_buy_price[ticker]
                self.inventory[ticker] += quantity
                # Update average buy price
                if old_inv > 0:
                    self.avg_buy_price[ticker] = (old_avg * old_inv + price * quantity) / (old_inv + quantity)
                else:
                    self.avg_buy_price[ticker] = price
                    
                # Reward: slightly negative for buying (we want profit from selling)
                reward = -0.05
                
            else:  # SELL
                self.inventory[ticker] -= quantity
                # Reward based on profit
                if self.avg_buy_price[ticker] > 0:
                    profit_per_share = price - self.avg_buy_price[ticker]
                    reward = profit_per_share * quantity * 0.1  # Scale reward
                    if reward > 0:
                        self.successful_trades += 1
                    self.total_profit += profit_per_share * quantity
                else:
                    reward = 0.1  # Small reward for selling when no position
                    
            self.trades_count += 1
        else:
            reward = -0.1  # Penalty for failed order
            
        return reward
    
    def place_order(self, order_type: str, ticker: str, quantity: int, price: float) -> bool:
        """Place an order via the API."""
        try:
            payload = {
                "type": order_type,
                "ticker": ticker,
                "quantity": quantity,
                "price": price,
                "traderName": self.name,
                "isBot": True
            }
            
            response = requests.post(
                f"{API_URL}/orders",
                json=payload,
                timeout=5
            )
            
            if response.status_code in (200, 201):
                self.orders_placed += 1
                order_data = response.json()
                action_emoji = "🟢" if order_type == "BUY" else "🔴"
                print(f"[{datetime.now().strftime('%H:%M:%S')}] � {self.name}: "
                      f"{action_emoji} {order_type} {quantity}x {ticker} @ ${price:.2f} "
                      f"-> Order #{order_data.get('id', '?')} "
                      f"[ε={self.epsilon:.2f} profit=${self.total_profit:.2f}]")
                return True
            return False
            
        except requests.exceptions.RequestException:
            return False
    
    def run(self):
        """Main trading loop with RL."""
        print(f"🧠 {self.name} started with Q-Learning (ε={self.epsilon:.2f})")
        time.sleep(random.uniform(0, 2))
        
        while self.running:
            try:
                # Pick a random ticker
                ticker = random.choice(TICKERS)
                
                # Get current state
                market_price = self.simulate_price(ticker)
                state = self.get_state(ticker)
                
                # Choose action using epsilon-greedy
                action = self.choose_action(state)
                
                # Execute action and get reward
                reward = self.execute_action(ticker, action, market_price)
                
                # Get new state after action
                next_state = self.get_state(ticker)
                
                # Update Q-table
                self.update_q_value(state, action, reward, next_state)
                
                # Random interval (0.5-2s, avg ~1s)
                time.sleep(random.uniform(0.5, 2.0))
                
            except Exception as e:
                print(f"[{self.name}] Error: {e}")
                time.sleep(2)
    
    def save_q_table(self):
        """Save Q-table to file for persistence."""
        try:
            np.save(f'/tmp/q_table_{self.bot_id}.npy', self.q_table)
        except:
            pass
    
    def load_q_table(self):
        """Load Q-table from file if exists."""
        try:
            self.q_table = np.load(f'/tmp/q_table_{self.bot_id}.npy')
            print(f"🧠 {self.name}: Loaded existing Q-table")
        except:
            print(f"🧠 {self.name}: Starting with fresh Q-table")
    
    def stop(self):
        """Stop the bot and save Q-table."""
        self.running = False
        self.save_q_table()
        print(f"🛑 {self.name} stopped. Orders: {self.orders_placed}, "
              f"Trades: {self.trades_count}, Profit: ${self.total_profit:.2f}")


def main():
    print("=" * 70)
    print("  � AI MARKET MAKER BOTS - REINFORCEMENT LEARNING")
    print(f"  API: {API_URL}")
    print(f"  Bot Count: {BOT_COUNT}")
    print("  Algorithm: Q-Learning with ε-greedy exploration")
    print("=" * 70)
    
    # Wait for backend
    print("\n⏳ Waiting for backend...")
    for i in range(30):
        try:
            response = requests.get(f"{API_URL}/orders", timeout=5)
            if response.status_code == 200:
                print("✅ Backend ready!")
                break
        except:
            pass
        print(f"   Retry {i + 1}/30...")
        time.sleep(2)
    else:
        print("❌ Backend not available.")
        return
    
    # Create RL bots
    bots = []
    threads = []
    
    for i in range(BOT_COUNT):
        bot = QLearningTrader(i + 1)
        bots.append(bot)
        thread = threading.Thread(target=bot.run, daemon=True)
        threads.append(thread)
        thread.start()
    
    print(f"\n🚀 {BOT_COUNT} RL bots are now trading!\n")
    
    # Stats loop
    try:
        while True:
            time.sleep(15)
            total_orders = sum(b.orders_placed for b in bots)
            total_profit = sum(b.total_profit for b in bots)
            avg_epsilon = sum(b.epsilon for b in bots) / len(bots)
            print(f"📊 Orders: {total_orders} | Total Profit: ${total_profit:.2f} | Avg ε: {avg_epsilon:.3f}")
            
            # Save Q-tables periodically
            for bot in bots:
                bot.save_q_table()
                
    except KeyboardInterrupt:
        print("\n🛑 Shutting down...")
        for bot in bots:
            bot.stop()


if __name__ == "__main__":
    main()
