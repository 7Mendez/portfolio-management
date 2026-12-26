# frozen_string_literal: true

require 'portfolio_management'
require_relative 'plan_table'

source = PortfolioManagement::Stock.new(symbol: 'CASHCO', current_price: 100)
meta = PortfolioManagement::Stock.new(symbol: 'META', current_price: 600, quantity_increment: '0.01')
apple = PortfolioManagement::Stock.new(symbol: 'AAPL', current_price: 300)
account = PortfolioManagement::Portfolio.new(
  positions: [PortfolioManagement::Position.new(stock: source, quantity: 100)],
  target_allocation: [[meta, 50], [apple, 50]]
)
PlanTable.print(account)
