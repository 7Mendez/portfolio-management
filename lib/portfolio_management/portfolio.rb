# frozen_string_literal: true

module PortfolioManagement
  # Only quotes change after construction. Missing holdings and weights default to zero.
  class Portfolio
    def initialize(positions:, target_allocation:)
      raise ValidationError, :invalid_positions unless positions.is_a?(Array)
      raise ValidationError, :invalid_target_allocation unless target_allocation.is_a?(Array)

      @quotes = {}
      @units = Hash.new(0)
      @weights = Hash.new(0)
      positions.each { |holding| add_position(holding) }
      Decimal.exact { load_targets(target_allocation) }

      @quotes.freeze
    end

    def current_price(symbol)
      quote(symbol).current_price
    end

    def update_price(symbol, price)
      replacement = quote(symbol).reprice(price)
      @quotes = @quotes.merge(symbol => replacement).freeze
      replacement.current_price
    end

    def total_value
      Decimal.exact { value_at(@quotes) }
    end

    def rebalance
      quotes = @quotes
      Decimal.exact { Actions::RebalancePortfolio.call(quotes, @units, @weights, value_at(quotes)) }
    end

    private

    def value_at(quotes)
      @units.sum { |symbol, quantity| quotes.fetch(symbol).current_price * quantity }
    end

    def quote(symbol)
      InputText.validate_symbol!(symbol)

      @quotes.fetch(symbol) { raise ValidationError.new(:unknown_symbol, symbol) }
    end

    def add_position(holding)
      raise ValidationError, :invalid_position unless holding.is_a?(Position)

      symbol = holding.stock.symbol
      raise ValidationError.new(:duplicate_position, symbol) if @units.key?(symbol)

      @quotes[symbol] = holding.stock
      @units[symbol] = holding.quantity
    end

    def load_targets(entries)
      entries.each do |entry|
        # Destructuring first would silently discard extra values.
        raise ValidationError, :invalid_target_entry unless entry.is_a?(Array) && entry.size == 2
        raise ValidationError, :invalid_stock unless entry.first.is_a?(Stock)

        add_target(*entry)
      end
      raise ValidationError, :invalid_allocation_total unless @weights.values.sum == 100
    end

    def add_target(stock, weight)
      symbol = stock.symbol
      raise ValidationError.new(:duplicate_target, symbol) if @weights.key?(symbol)

      existing = @quotes[symbol] ||= stock
      raise ValidationError.new(:conflicting_stock, symbol) unless existing.compatible?(stock)

      @weights[symbol] = Decimal.read(weight, :invalid_weight, symbol) { |n| n.between?(0, 100) }
    end
  end
end
