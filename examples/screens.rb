# frozen_string_literal: true

# Keep pipes and plain terminals line-oriented. Only redraw an interactive terminal.
module Screens
  private

  def screen?
    $stdin.tty? && $stdout.tty? && ENV['TERM'] != 'dumb' && !ENV.key?('PLAIN')
  end

  def screen(step)
    print "\e[2J\e[H"
    width = columns - 2
    puts paint("╭#{'─' * width}╮")
    puts paint("│#{'  PORTFOLIO'.ljust(width - 22)}Simulador de cartera  │", :strong)
    puts paint("╰#{'─' * width}╯")
    puts "  #{step}/3    #{%w[Posiciones Distribución Resultados].fetch(step - 1)}     ·    :q Salir"
  end

  def target_screen(entries)
    screen(2)
    total = @positions.sum(&:market_value)
    puts '', paint("  Capital total    #{money(total)}", :strong)
    rows = @positions.each_with_index.map { |position, i| target_row(position, entries[i], total, i) }
    table('Distribución objetivo', %w[# Activo Acciones Valor Actual Objetivo], rows)
    puts
    draw_progress(100 - entries.sum(&:last))
    puts
  end

  def target_row(position, entry, total, index)
    value = position.market_value
    [(index + 1).to_s, position.stock.symbol, number(position.quantity), money(value),
     weight(value, total), entry ? "#{number(entry.last)}%" : '—']
  end

  def interactive_targets
    entries = []
    @positions.each { |position| capture_weight(entries, position.stock) }
    loop do
      target_screen(entries)
      return entries if accepted?(entries)

      edit_weight(entries)
    end
  end

  def capture_weight(entries, stock)
    remaining = 100 - entries.sum(&:last)
    return entries << [stock, 0] if remaining.zero?

    target_screen(entries)
    puts '  Usa 0 para salir de una posición.'
    entries << [stock, read_percent("#{stock.symbol} (%) [Enter = #{number(remaining)}%]", remaining)]
  end

  def accepted?(entries)
    if entries.sum(&:last) < 100
      puts paint('Falta asignar saldo. Elige una fila.', :sell)
      return false
    end

    loop do
      choice = ask('[Enter] Calcular   [E] Editar').downcase
      return choice.empty? if choice.empty? || choice == 'e'
    end
  end
end
