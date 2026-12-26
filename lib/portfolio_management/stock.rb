# frozen_string_literal: true

module PortfolioManagement
  # Immutable quote. A new price replaces the quote in one portfolio only.
  class Stock
    attr_reader :symbol, :current_price, :quantity_increment

    def initialize(symbol:, current_price:, quantity_increment: 1)
      InputText.validate_symbol!(symbol)

      @symbol = symbol.dup.freeze
      @current_price = Decimal.read(current_price, :invalid_price, @symbol, &:positive?)
      @quantity_increment = Decimal.read(quantity_increment, :invalid_increment, @symbol, &:positive?)
      freeze
    end

    def reprice(price)
      self.class.new(symbol:, current_price: price, quantity_increment:)
    end

    def compatible?(other)
      current_price == other.current_price && quantity_increment == other.quantity_increment
    end
  end
end
