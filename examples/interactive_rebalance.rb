# frozen_string_literal: true

require 'portfolio_management'
require_relative 'plan_table'

# Shared prompts for the sample and manual portfolios.
module ConsoleInput
  include Terminal

  private

  def ask(prompt)
    print paint('› '), prompt, prompt.end_with?('?') ? ' ' : ': '
    $stdout.flush
    answer = $stdin.readline.strip
    puts unless $stdin.tty?
    throw :quit if answer.casecmp?(':q')

    answer
  end

  def decimal(prompt, default: nil)
    loop do
      text = ask(prompt)
      return default if text.empty? && default

      value = BigDecimal(text) if text.match?(/\A\d+(?:\.\d+)?\z/)
      return value if value && yield(value)

      puts paint('Dato inválido. Revisa el rango y usa punto decimal.', :error)
    end
  end
end

# Capture a complete allocation before proposing trades.
module TargetInput
  include ConsoleInput

  private

  def show_distribution(positions)
    total = positions.sum(&:market_value)
    rows = positions.map do |position|
      stock = position.stock
      value = position.market_value
      [stock.symbol, number(stock.current_price), number(position.quantity), number(value), weight(value, total)]
    end
    table('Distribución actual', %w[Activo Precio Acciones Valor Peso], rows)
    puts '', paint("Valor actual: #{number(total)}", :strong)
  end

  def allocation(positions)
    loop do
      section('02 / 03   Distribución objetivo')
      puts 'Usa 0% para salir de una posición.'
      targets = read_weights(positions)
      total = targets.sum(&:last)
      return targets if total == 100

      puts paint("Suma: #{percent(total)}%. Debe ser 100%.", :error), 'Repite los porcentajes.'
    end
  end

  def read_weights(positions)
    remaining = BigDecimal(100)
    positions.map do |position|
      stock = position.stock
      prompt = "#{stock.symbol} (%) [Enter = #{percent(remaining)}%]"
      weight = decimal(prompt, default: remaining) { |n| n.between?(0, remaining) }
      remaining -= weight
      progress(remaining)
      [stock, weight]
    end
  end

  def progress(remaining)
    size = (columns - 26).clamp(0, 24)
    filled = ((100 - remaining) * size / 100).floor
    bar = ('█' * filled) + ('░' * (size - filled))
    puts paint(bar, remaining.zero? ? :buy : :accent) + "  Por asignar: #{percent(remaining)}%"
  end

  def percent(value)
    value.to_s('F').delete_suffix('.0')
  end
end

# A count takes the first stocks. Commas select specific rows.
module SampleMenu
  include ConsoleInput

  SAMPLES = { 'AAPL' => 200, 'AMZN' => 100, 'TSLA' => 250, 'META' => 600, 'MSFT' => 400 }.freeze

  private

  def choose_samples
    show_menu
    loop do
      choice = ask('Selección').downcase
      return if choice == 'm'

      selection = parse_selection(choice)
      return selection if selection

      puts paint('Usa números del 1 al 5 sin repetir.', :error)
    end
  end

  def show_menu
    section('01 / 03   Posiciones actuales')
    puts 'Precios ficticios por acción'
    SAMPLES.each_with_index do |(symbol, price), index|
      puts format('  %<id>d   %<symbol>-5s  %<price>4d', id: index + 1, symbol:, price:)
    end
    puts paint('[Enter] Todos los activos', :strong), '[1–5]   Cantidad (3 = primeros tres)',
         '[1,3,5] Elegir filas por número', '[m]     Captura manual'
  end

  def parse_selection(choice)
    return SAMPLES if choice.empty?
    return SAMPLES.first(choice.to_i) if choice.match?(/\A[1-5]\z/)
    return unless choice.match?(/\A[1-5](?: *, *[1-5])+\z/)

    indices = choice.split(',').map(&:to_i)
    return unless indices.uniq == indices

    indices.map { |id| SAMPLES.to_a.fetch(id - 1) }
  end
end

# Keep the original holdings while the user adjusts the target percentages.
class InteractiveRebalance
  include TargetInput
  include SampleMenu

  def run
    section('PORTFOLIO  /  Simulador de cartera')
    puts 'Sin ejecución de órdenes', paint(':q  Salir en cualquier momento', :muted)
    catch(:quit) { session }
    puts paint('Sesión finalizada.', :muted)
  rescue EOFError, Interrupt
    puts "\nCaptura cancelada."
  end

  private

  def session
    positions = holdings
    loop do
      simulate(positions)
      puts
      break unless change_target?
    end
  end

  def simulate(positions)
    show_distribution(positions)
    targets = allocation(positions)
    section('03 / 03   Plan de reequilibrio')
    plan = PlanTable.new(positions:, target_allocation: targets)
    @preset ? plan.compare : plan.print
  end

  def change_target?
    loop do
      answer = ask('¿Probar otro objetivo? [s/N]').downcase
      case answer
      when 's', 'sí', 'si' then return true
      when '', 'n', 'no' then return false
      end

      puts 'Escribe s para recalcular o n para terminar.'
    end
  rescue EOFError
    false
  end

  def sample_positions(selection)
    step = BigDecimal('0.01')
    puts paint('Enter = 0 · Se admiten centésimas.', :muted)
    selection.map do |symbol, price|
      stock = PortfolioManagement::Stock.new(symbol:, current_price: price, quantity_increment: step)
      quantity = decimal("¿Cuántas acciones de #{symbol} tienes?", default: 0) { |n| (n % step).zero? }
      PortfolioManagement::Position.new(stock:, quantity:)
    end
  end

  def holdings
    selection = choose_samples
    @preset = !selection.nil?
    return sample_positions(selection) if selection

    count = decimal('Número de activos manuales') { |n| n.positive? && n.frac.zero? }.to_i

    manual_positions(count)
  end

  def manual_positions(count)
    puts 'Incluye activos nuevos con cantidad 0.', 'Usa punto decimal, sin separadores.'
    entries = {}
    until entries.size == count
      symbol = next_symbol(entries, count)
      entries[symbol] = position(symbol)
    end
    entries.values
  end

  def next_symbol(entries, count)
    loop do
      symbol = ask("\nSímbolo del activo #{entries.size + 1} de #{count}").upcase
      return symbol if symbol.match?(/\A[[:graph:]]+\z/) && !entries.key?(symbol)

      puts 'Escribe un símbolo sin espacios y sin repetir.'
    end
  end

  def position(symbol)
    price = decimal('Precio actual (> 0)', &:positive?)
    step = decimal('Incremento [Enter = 1, ej. 0.01]', default: BigDecimal(1), &:positive?)
    stock = PortfolioManagement::Stock.new(symbol:, current_price: price, quantity_increment: step)
    quantity = decimal("Cantidad (múltiplo de #{step.to_s('F').sub(/\.0$/, '')})") do |n|
      (n % step).zero?
    end
    PortfolioManagement::Position.new(stock:, quantity:)
  end
end

InteractiveRebalance.new.run
