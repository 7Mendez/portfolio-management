# frozen_string_literal: true

# Only the presentation layer projects the plan onto the original positions.
class PlanTable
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
    puts "Valor de la cartera: #{number(@total)}"
    table('Cartera actual', %w[Activo Precio Acciones Valor Peso Objetivo], @stocks.map { |s| current(s) })
    operations
    table('Cartera proyectada', %w[Activo Acciones Valor Peso Objetivo], projected)
    puts "Efectivo restante: #{number(@plan.remaining_cash)}"
  end

  private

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

  def table(title, headers, rows)
    widths = [headers, *rows].transpose.map { |column| column.map(&:length).max }
    template = widths.map { |width| "%#{width}s" }.join(' | ').sub('%', '%-')
    puts "\n#{title}", format(template, *headers), widths.map { |width| '-' * width }.join('-+-')
    rows.each { |row| puts format(template, *row) }
  end
end
