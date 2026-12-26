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
    entries = initial_weights
    loop do
      target_screen(entries)
      case target_action(entries)
      when :calculate then return entries
      when :reset then entries = initial_weights
      when :add then add_target(entries)
      when :edit then edit_weight(entries)
      end
    end
  end

  def initial_weights
    entries = []
    @positions.each { |position| capture_weight(entries, position.stock) }
    entries
  end

  def capture_weight(entries, stock)
    remaining = 100 - entries.sum(&:last)
    return entries << [stock, 0] if remaining.zero?

    target_screen(entries)
    puts '  Usa 0 para salir de una posición.'
    entries << [stock, read_percent("#{stock.symbol} (%) [Enter = #{number(remaining)}%]", remaining)]
  end

  def target_action(entries)
    complete = entries.sum(&:last) == 100
    puts '  [A] Agregar activo   [R] Reiniciar porcentajes'
    prompt = complete ? '[Enter] Calcular   [E] Editar' : '[Enter] Editar una fila'
    actions = { 'a' => :add, 'e' => :edit, 'r' => :reset, '' => complete ? :calculate : :edit }
    loop do
      action = actions[ask(prompt).downcase]
      return action if action

      puts 'Elige A, R, E o Enter.'
    end
  end

  def add_target(entries)
    stock = @preset ? available_sample(entries) : manual_target(entries)
    return unless stock

    @positions << PortfolioManagement::Position.new(stock:, quantity: 0)
    if entries.sum(&:last) == 100
      entries << [stock, 0]
      puts 'Libera porcentaje de una fila para el nuevo activo.'
      edit_weight(entries)
    else
      capture_weight(entries, stock)
    end
  end

  def available_sample(entries)
    available = SampleMenu::SAMPLES.except(*entries.map { |stock, _| stock.symbol })
    if available.empty?
      ask('Todos incluidos. Enter para volver')
      return
    end

    available.each { |symbol, price| puts "  #{symbol}  #{money(price)}" }
    symbol = new_symbol { |name| available.key?(name) }
    return unless symbol

    PortfolioManagement::Stock.new(symbol:, current_price: available.fetch(symbol), quantity_increment: '0.01')
  end

  def manual_target(entries)
    symbol = new_symbol { |name| entries.none? { |stock, _| stock.symbol == name } }
    manual_stock(symbol) if symbol
  end

  def new_symbol
    loop do
      symbol = ask('Símbolo nuevo [Enter para volver]').upcase
      return if symbol.empty?
      return symbol if symbol.match?(/\A[[:graph:]]+\z/) && yield(symbol)

      puts 'Símbolo no disponible o ya incluido.'
    end
  end
end
