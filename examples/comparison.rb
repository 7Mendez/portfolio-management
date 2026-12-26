# frozen_string_literal: true

# Each alternative starts from the same position order and prices.
module Comparison
  def compare(compact: false)
    whole = whole_plan if @units.values.all? { |quantity| quantity.frac.zero? }
    return overview(whole) if compact

    comparison_table(whole)
    metrics(whole) if whole && @total.positive?
    summaries(whole)
  end

  def summaries(whole)
    if whole
      puts(whole.render_lines { whole.summary('A · Acciones enteras') })
    else
      puts 'Enteras no disponibles.', 'Ya hay fracciones en la cartera.'
    end
    summary('B · Fraccionarias (0.01)')
  end

  def overview(whole)
    comparison_table(whole)
    return puts '  Sin capital para distribuir.' if @total.zero?

    rows = [['Fracciones', *indicators]]
    rows.unshift(['Enteras', *whole.indicators]) if whole
    table('Resultado por modalidad', %w[Modalidad Invertido Efectivo Órdenes Desvío], rows)
    puts '', paint('  Operaciones propuestas')
    puts whole ? whole.instructions('Enteras') : '    Enteras · No aplican con posiciones fraccionarias.'
    puts instructions('Fracciones')
  end

  def instructions(label)
    if @trades.empty?
      reason = @plan.warning ? 'Sin cambios. Ningún plan evaluado mejora el ajuste.' : 'Objetivo cumplido'
      return "    #{label} · #{reason}"
    end

    @plan.trades.map.with_index do |trade, index|
      action = trade.side == :sell ? 'Vender' : 'Comprar'
      text = "#{action} #{number(trade.quantity)} #{trade.symbol} por #{money(trade.amount)}"
      "    #{(index.zero? ? label : '').ljust(12)}#{highlight(text, action)}"
    end
  end

  def summary(label)
    puts '', paint(label)
    operations
    puts '', paint("Efectivo restante: #{number(@plan.remaining_cash)}", :strong)
  end

  def details
    if @units.values.all? { |quantity| quantity.frac.zero? }
      section('A · Acciones enteras')
      whole = whole_plan
      puts(whole.render_lines { whole.print_result })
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
    [money(@total - cash), money(cash), @trades.size.to_s, "#{number(points)} pp"]
  end

  private

  def deviation
    @stocks.sum do |stock|
      value = (@units.fetch(stock, 0) + change(stock)) * stock.current_price
      ((value * 100) - (@total * @targets.fetch(stock))).abs
    end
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
