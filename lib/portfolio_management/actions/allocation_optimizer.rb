# frozen_string_literal: true

module PortfolioManagement
  module Actions
    # All candidate portfolios keep the same capital, including cash.
    class AllocationOptimizer
      PERCENT = BigDecimal('0.01')

      def self.floor_quantity(budget, stock)
        step = stock.quantity_increment
        budget.div(stock.current_price * step) * step
      end

      def initialize(quotes, units, weights, capital)
        @quotes = quotes
        @units = units
        @weights = weights
        @capital = capital
        @base = {}
        @gaps = {}
      end

      def call
        current = build_base
        cash = @gaps.values.sum
        return @base if cash < current
        return {} if current.zero?

        rescue_step(cash, current)
      end

      private

      # With a zero cash target, half the L1 distance equals the sum of
      # positive deficits. All base amounts are rounded down, so this is cash.
      def build_base
        @quotes.sum do |symbol, stock|
          target = @capital * @weights[symbol] * PERCENT
          price = stock.current_price
          quantity = self.class.floor_quantity(target, stock)
          @base[symbol] = quantity
          @gaps[symbol] = target - (quantity * price)
          [target - (@units[symbol] * price), 0].max
        end
      end

      # One step closes the entire remaining gap for that symbol. Compare
      # gaps once instead of rebuilding a portfolio for every possible trade.
      def rescue_step(cash, current)
        symbol = best_affordable(cash)
        if symbol && cash - @gaps.fetch(symbol) < current
          @base[symbol] += @quotes.fetch(symbol).quantity_increment
          return @base
        end

        cash == @capital ? :insufficient_capital : :no_improvement
      end

      def best_affordable(cash)
        eligible = @gaps.each_key.lazy.select do |symbol|
          stock = @quotes.fetch(symbol)
          @gaps[symbol].positive? && stock.current_price * stock.quantity_increment <= cash
        end
        eligible.min_by { |symbol| [-@gaps[symbol], symbol] }
      end
    end
  end
end
