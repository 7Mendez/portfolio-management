# frozen_string_literal: true

module PortfolioManagement
  # Public codes stay stable even if the host translates the messages.
  class ValidationError < ArgumentError
    FIELDS = {
      invalid_positions: :positions, invalid_position: :positions,
      invalid_target_allocation: :target_allocation, invalid_target_entry: :target_allocation,
      invalid_stock: :stock,
      invalid_symbol: :symbol, unknown_symbol: :symbol, invalid_price: :current_price,
      invalid_increment: :quantity_increment, duplicate_position: :positions,
      invalid_quantity: :quantity, incompatible_quantity: :quantity, conflicting_stock: :stock,
      invalid_weight: :target_allocation, invalid_allocation_total: :target_allocation,
      duplicate_target: :target_allocation
    }.freeze
    attr_reader :code, :field, :symbol

    def initialize(code, symbol = nil)
      @code = code
      @symbol = symbol
      @field = FIELDS.fetch(code)
      super([symbol, field, code.to_s.tr('_', ' ')].compact.join(' - '))
    end
  end

  # Validate before strip or regexp matching, which can raise on malformed bytes.
  module InputText
    def self.valid?(text)
      text.is_a?(String) && (text.ascii_only? || (text.encoding == Encoding::UTF_8 && text.valid_encoding?))
    end

    def self.validate_symbol!(symbol)
      raise ValidationError, :invalid_symbol unless valid?(symbol) && !symbol.strip.empty?
    end
  end

  # Parse only exact inputs. Converting a Float here would hide earlier rounding.
  module Decimal
    # Scope arithmetic to this operation, even when validation raises.
    def self.exact
      BigDecimal.save_limit do
        BigDecimal.limit(0)
        yield
      end
    end

    def self.read(input, code, symbol)
      value = parse(input)
      return value if value&.finite? && yield(value)

      raise ValidationError.new(code, symbol)
    end

    def self.parse(input)
      case input
      when BigDecimal then input
      when Integer then BigDecimal(input)
      when String then BigDecimal(input) if InputText.valid?(input) && input.match?(/\A[+-]?\d+(?:\.\d+)?\z/)
      end
    end
  end
end
