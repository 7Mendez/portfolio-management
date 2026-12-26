# frozen_string_literal: true

require 'portfolio_management'

# Tuple per symbol: opening units, target %, final units, price, step.
class PortfolioGenerator
  include PortfolioManagement

  attr_reader :account, :expected

  def initialize
    @positions = []
    @targets = []
    @expected = {}
  end

  def add(symbol, units, weight, final, limits = [10, 1])
    price, step = limits
    asset = Stock.new(symbol:, current_price: price, quantity_increment: step)
    @positions << Position.new(stock: asset, quantity: units) if units.positive?
    @targets << [asset, weight] if weight.positive?
    delta = final - units
    return if delta.zero?

    @expected[symbol] = [delta.positive? ? :buy : :sell, delta.abs, delta.abs * price]
  end

  def standard(size, mode, offset = 0)
    weight = BigDecimal(100) / size
    size.times do |i|
      units = opening_units(mode, i, size, offset)
      add("S#{i}", units, weight, 2)
    end
  end

  def opening_units(mode, index, size, offset)
    return 2 if mode == 9

    overweight = mode == 10 ? index < size / 2 : (index + offset).even?
    overweight ? 3 : 1
  end

  def disjoint
    1000.times do |i|
      add("A#{i}", 2, 0, 0)
      add("B#{i}", 0, BigDecimal('0.1'), 2)
    end
  end

  def mixed
    100.times do |i|
      add("C#{i}", 100, 0, 0, [100, 1])
      add("M#{i}", 0, BigDecimal('0.5'), BigDecimal('8.33'), [600, '0.01'])
      add("A#{i}", 0, BigDecimal('0.5'), 16, [300, 1])
    end
  end

  def precise
    1000.times do |i|
      percent, final = i.even? ? %w[0.09999995 1.999999] : %w[0.10000005 2.000001]
      add("S#{i}", 2, BigDecimal(percent), BigDecimal(final), [10, '0.000001'])
    end
  end

  def rescue_tie
    add('SOURCE', 1, 0, 0)
    1000.times { |i| add("S#{i}", 0, BigDecimal('0.1'), i.zero? ? 1 : 0) }
  end

  def populate(mode, size, index)
    case mode
    when 11 then disjoint
    when 12 then mixed
    when 13 then precise
    when 14 then rescue_tie
    else standard(size, mode, index)
    end
  end

  def prepare(mode, size, index)
    populate(mode, size, index)
    random = Random.new(2026 + index)
    @account = Portfolio.new(positions: @positions.shuffle(random:), target_allocation: @targets.shuffle(random:))
    @cash = mode == 12 ? 20_200 : 0
    self
  end

  def verify(result)
    raise 'residual' unless result.remaining_cash == @cash && result.warning.nil?
    raise 'count' unless result.trades.size == expected.size

    verify_trades(result)
  end

  def verify_trades(result)
    actual = result.trades.to_h { |t| [t.symbol, [t.side, t.quantity, t.amount]] }
    raise 'unexpected trades' unless expected == actual
  end
end
