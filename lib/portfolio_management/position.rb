# frozen_string_literal: true

module PortfolioManagement
  # Quantity held at a particular quote.
  class Position
    attr_reader :stock, :quantity

    def initialize(stock:, quantity:)
      raise ValidationError, :invalid_stock unless stock.is_a?(Stock)

      @stock = stock
      @quantity = Decimal.read(quantity, :invalid_quantity, stock.symbol) { |n| n >= 0 }
      compatible = Decimal.exact { (@quantity % stock.quantity_increment).zero? }
      raise ValidationError.new(:incompatible_quantity, stock.symbol) unless compatible

      freeze
    end

    def market_value
      Decimal.exact { quantity * stock.current_price }
    end
  end
end
