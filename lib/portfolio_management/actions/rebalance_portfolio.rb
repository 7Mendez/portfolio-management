# frozen_string_literal: true

module PortfolioManagement
  module Actions
    # Build recommendations from final quantities, never from intermediate orders.
    class RebalancePortfolio
      def self.call(...)
        new(...).call
      end

      def initialize(quotes, units, weights, capital)
        @quotes = quotes
        @units = units
        @optimizer = AllocationOptimizer.new(quotes, units, weights, capital)
      end

      def call
        target = @optimizer.call
        return RebalanceResult.new([].freeze, 0, target) if target.is_a?(Symbol)

        trades = target.filter_map { |symbol, quantity| trade_for(symbol, quantity) }
        cash = trades.sum { |trade| trade.side == :sell ? trade.amount : -trade.amount }
        RebalanceResult.new(trades.freeze, cash, nil)
      end

      private

      def trade_for(symbol, quantity)
        delta = quantity - @units[symbol]
        return if delta.zero?

        amount = delta.abs * @quotes.fetch(symbol).current_price
        Trade.new(symbol, delta.positive? ? :buy : :sell, delta.abs, amount)
      end
    end
  end
end
