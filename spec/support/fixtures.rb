# frozen_string_literal: true

require_relative 'scenarios'
# Independent input builder. Each row is symbol, price, quantity, target percent, step.
module Fixtures
  include Scenarios

  def stock(symbol = 'META', price = 500, step = 1)
    PortfolioManagement::Stock.new(symbol: symbol, current_price: price, quantity_increment: step)
  end

  def position(asset, units)
    PortfolioManagement::Position.new(stock: asset, quantity: units)
  end

  def portfolio(positions, targets)
    PortfolioManagement::Portfolio.new(positions: positions, target_allocation: targets)
  end

  def build(rows)
    holdings = []
    targets = []
    rows.each do |symbol, price, units, weight, step|
      step ||= 1
      holdings << position(stock(symbol, price, step), units) if units
      targets << [stock(symbol, price, step), weight] if weight
    end
    portfolio(holdings, targets)
  end

  def plan(account)
    result = account.rebalance
    [result.trades.map { |t| [t.symbol, t.side, t.quantity, t.amount] }.sort, result.remaining_cash, result.warning]
  end

  def decimal(value)
    BigDecimal(value.to_s)
  end
end
