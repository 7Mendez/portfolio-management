# frozen_string_literal: true

require 'portfolio_management'
require_relative 'plan_table'

meta = PortfolioManagement::Stock.new(symbol: 'META', current_price: 600)
apple = PortfolioManagement::Stock.new(symbol: 'AAPL', current_price: 200)
account = PortfolioManagement::Portfolio.new(
  positions: [PortfolioManagement::Position.new(stock: meta, quantity: 10),
              PortfolioManagement::Position.new(stock: apple, quantity: 20)],
  target_allocation: [[meta, 30], [apple, 70]]
)

PlanTable.print(account)
