# frozen_string_literal: true

# Each alternative starts from the same position order and prices.
module Comparison
  def compare
    whole = whole_plan if @units.values.all? { |quantity| quantity.frac.zero? }
    comparison_table(whole)
    metrics(whole) if whole && @total.positive?
    if whole
      whole.summary('A · Acciones enteras')
    else
      puts 'Enteras no disponibles.', 'Ya hay fracciones en la cartera.'
    end
    summary('B · Fraccionarias (0.01)')
  end

  def summary(label)
    puts '', paint(label)
    operations
    puts '', paint("Efectivo restante: #{number(@plan.remaining_cash)}", :strong)
  end

  def details
    if @units.values.all? { |quantity| quantity.frac.zero? }
      section('A · Acciones enteras')
      whole_plan.print_result
    end
    section('B · Fraccionarias (0.01)')
    print_result
  end

  def projected_weights
    @stocks.map do |stock|
      quantity = @units.fetch(stock, 0) + change(stock)
      weight(quantity * stock.current_price, @total)
    end << weight(@plan.remaining_cash, @total)
  end

  def indicators
    cash = @plan.remaining_cash
    points = ((deviation + (cash * 100)) / @total).round(2)
    [amount(@total - cash), amount(cash), @trades.size.to_s, "#{number(points)} pp"]
  end

  private

  def deviation
    @stocks.sum do |stock|
      value = (@units.fetch(stock, 0) + change(stock)) * stock.current_price
      ((value * 100) - (@total * @targets.fetch(stock))).abs
    end
  end

  def amount(value)
    integer, fraction = number(value).split('.')
    grouped = integer.reverse.scan(/.{1,3}/).join(',').reverse
    "#{grouped}.#{fraction.to_s.ljust(2, '0')}"
  end

  def metrics(whole)
    labels = %W[Invertido Efectivo Operaciones Desviaci\u00F3n]
    table('Resumen', %w[Indicador Enteras Fracciones], labels.zip(whole.indicators, indicators))
  end

  def comparison_table(whole)
    rows = @stocks.map do |stock|
      value = @units.fetch(stock, 0) * stock.current_price
      [stock.symbol, weight(value, @total), target(stock)]
    end
    rows << ['Efectivo', weight(0, @total), '0%']
    append_results(rows, whole)
    table('Cartera proyectada', %w[Activo Actual Objetivo Enteras Fracciones], rows)
  end

  def append_results(rows, whole)
    integers = whole&.projected_weights
    fractions = projected_weights
    rows.each_with_index do |row, index|
      row.push(integers ? integers[index] : '—', fractions[index])
    end
  end
end
