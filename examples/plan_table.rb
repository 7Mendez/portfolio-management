# frozen_string_literal: true

require_relative 'terminal'

# Only the presentation layer projects the plan onto the original positions.
class PlanTable
  include Terminal

  WARNINGS = {
    insufficient_capital: 'Capital insuficiente para mejorar la distribución.',
    no_improvement: 'Ninguna operación evaluada mejora la distribución.'
  }.freeze

  def initialize(positions:, target_allocation:)
    account = PortfolioManagement::Portfolio.new(positions:, target_allocation:)
    @total = account.total_value
    @plan = account.rebalance
    @trades = @plan.trades.to_h { |trade| [trade.symbol, trade] }
    @units = positions.to_h { |position| [position.stock, position.quantity] }
    @targets = target_allocation.to_h
    @stocks = @units.keys | @targets.keys
  end

  def print
    print_current
    print_result
  end

  def compare
    print_current
    section('A · Acciones enteras')
    if @units.values.all? { |quantity| quantity.frac.zero? }
      whole_plan.print_result
    else
      puts 'Las posiciones iniciales incluyen fracciones. El plan entero requiere cantidades enteras.'
    end
    section('B · Fraccionarias (0.01)')
    print_result
  end

  def print_current
    puts paint("Valor de la cartera: #{number(@total)}", :strong)
    table('Cartera actual', %w[Activo Precio Acciones Valor Peso Objetivo], @stocks.map { |s| current(s) })
  end

  def print_result
    operations
    table('Cartera proyectada', %w[Activo Acciones Valor Peso Objetivo], projected)
    puts
    puts paint("Efectivo restante: #{number(@plan.remaining_cash)}", :strong)
  end

  private

  def whole_plan
    positions = @units.map do |stock, quantity|
      whole = PortfolioManagement::Stock.new(symbol: stock.symbol, current_price: stock.current_price)
      PortfolioManagement::Position.new(stock: whole, quantity:)
    end
    targets = positions.map(&:stock).zip(@units.keys.map { |stock| @targets.fetch(stock) })
    PlanTable.new(positions:, target_allocation: targets)
  end

  def current(stock)
    units = @units.fetch(stock, 0)
    value = units * stock.current_price
    [stock.symbol, number(stock.current_price), number(units), number(value), weight(value), target(stock)]
  end

  def operations
    return puts("\nSin capital para distribuir.") if @total.zero?

    if @trades.empty?
      message = WARNINGS.fetch(@plan.warning, 'La cartera coincide con el objetivo.')
      return puts("\nSin operaciones. #{message}")
    end

    rows = @plan.trades.map do |trade|
      [trade.symbol, trade.side == :sell ? 'Vender' : 'Comprar', number(trade.quantity), number(trade.amount)]
    end
    table('Operaciones propuestas', %w[Activo Operación Acciones Importe], rows)
  end

  def projected
    rows = @stocks.map do |stock|
      units = @units.fetch(stock, 0) + change(stock)
      value = units * stock.current_price
      [stock.symbol, number(units), number(value), weight(value), target(stock)]
    end
    cash = @plan.remaining_cash
    rows << ['Efectivo', '—', number(cash), weight(cash), '0%'] if cash.positive?
    rows
  end

  def change(stock)
    trade = @trades[stock.symbol]
    return 0 unless trade

    trade.side == :sell ? -trade.quantity : trade.quantity
  end

  def weight(value)
    return '—' if @total.zero?

    "#{number((value * 100 / @total).round(2))}%"
  end

  def target(stock)
    "#{number(@targets.fetch(stock, 0))}%"
  end

  def number(value)
    BigDecimal(value).to_s('F').delete_suffix('.0')
  end
end
