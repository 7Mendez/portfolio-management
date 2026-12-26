# frozen_string_literal: true

require 'portfolio_management'
require_relative 'plan_table'
require_relative 'screens'
require_relative 'terminal_input'

# Shared prompts for the sample and manual portfolios.
module ConsoleInput
  include TerminalInput
  include Terminal

  private

  def ask(prompt)
    print paint('  › '), prompt, prompt.end_with?('?') ? ' ' : ': '
    $stdout.flush
    answer = read_answer
    puts
    throw :quit if %w[q :q].include?(answer.downcase)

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
    targets = nil
    loop do
      section('02 / 03   Distribución objetivo')
      puts 'Usa 0% para salir de una posición.'
      targets ||= read_weights(positions)
      total = targets.sum(&:last)
      return targets if total == 100

      puts paint("Suma: #{percent(total)}%. Debe ser 100%.", :error)
      edit_weight(targets)
    end
  end

  def read_weights(positions)
    remaining = BigDecimal(100)
    positions.map do |position|
      stock = position.stock
      prompt = "#{stock.symbol} (%) [Enter = #{percent(remaining)}%]"
      next [stock, 0] if remaining.zero?

      weight = read_percent(prompt, remaining)
      remaining -= weight
      progress(remaining)
      [stock, weight]
    end
  end

  def read_percent(prompt, limit)
    decimal(prompt, default: limit) do |value|
      puts paint("Máximo disponible: #{number(limit)}%", :error) if value > limit
      value <= limit
    end
  end

  def edit_weight(targets)
    list_values(targets, '%') unless screen?
    index = row_index(targets.size)
    stock, old = targets[index]
    limit = 100 - targets.sum(&:last) + old
    targets[index][1] = read_percent("#{stock.symbol} (%) [Enter = #{number(limit)}%]", limit)
  end

  def list_values(entries, suffix = '')
    entries.each_with_index { |(stock, value), i| puts "  #{i + 1}  #{stock.symbol}  #{number(value)}#{suffix}" }
  end

  def row_index(size)
    decimal("Fila [1–#{size}]") { |n| n.frac.zero? && n.between?(1, size) }.to_i - 1
  end

  def progress(remaining)
    return puts "Por asignar: #{number(remaining)}%" if ENV.key?('PLAIN')

    draw_progress(remaining)
  end

  def draw_progress(remaining)
    size = (columns - 26).clamp(0, 24)
    filled = ((100 - remaining) * size / 100).floor
    bar = ('█' * filled) + ('░' * (size - filled))
    puts paint(bar, remaining.zero? ? :buy : :accent) + "  Por asignar: #{percent(remaining)}%"
  end

  def percent(value)
    number(value)
  end
end

# Single indices and lists both identify rows.
module SampleMenu
  include ConsoleInput

  SAMPLES = { 'AAPL' => 200, 'AMZN' => 100, 'TSLA' => 250, 'META' => 600, 'MSFT' => 400 }.freeze

  private

  def sample_positions(selection)
    step = BigDecimal('0.01')
    puts paint('Enter = 0 · Se admiten centésimas.', :muted)
    selection.map do |symbol, price|
      stock = PortfolioManagement::Stock.new(symbol:, current_price: price, quantity_increment: step)
      quantity = decimal("¿Cuántas acciones de #{symbol} tienes?", default: 0) { |n| (n % step).zero? }
      PortfolioManagement::Position.new(stock:, quantity:)
    end
  end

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
    screen? ? screen(1) : section('01 / 03   Posiciones actuales')
    companies = %w[Apple Amazon Tesla Meta Microsoft]
    rows = SAMPLES.map.with_index do |(symbol, price), index|
      [(index + 1).to_s, symbol, companies.fetch(index), "#{price}.00"]
    end
    table('Activos · Precios ficticios', ['#', 'Activo', 'Empresa', 'Precio'], rows)
    puts '', "  #{paint('[Enter]')}  Todos     #{paint('[m]')}  Manual",
         "  #{paint('[1–5]')}    Una fila  #{paint('[1,4]')}  Varias", ''
  end

  def parse_selection(choice)
    return SAMPLES if choice.empty?
    return unless choice.match?(/\A[1-5](?: *, *[1-5])*\z/)

    indices = choice.split(',').map(&:to_i)
    return unless indices.uniq == indices

    indices.map { |id| SAMPLES.to_a.fetch(id - 1) }
  end
end

# Keep the original holdings while the user adjusts the target percentages.
class InteractiveRebalance
  include Screens
  include ResultPages
  include TargetInput
  include SampleMenu

  def run
    puts paint('PORTFOLIO  /  Simulador de cartera') unless screen?
    puts 'Sin órdenes reales  ·  :q para salir' unless screen?
    fullscreen { catch(:quit) { session } }
    puts paint('Sesión finalizada.', :muted)
  rescue EOFError, Interrupt
    puts "\nCaptura cancelada."
  end

  private

  def session
    loop do
      @positions = holdings
      new_target
      break unless navigate == :restart
    end
  end

  def new_target
    show_distribution(@positions) unless screen?
    @targets = screen? ? interactive_targets : allocation(@positions)
    simulate
  end

  def simulate
    section('03 / 03   Plan de reequilibrio') unless screen?
    @plan = PlanTable.new(positions: @positions, target_allocation: @targets)
    present { @preset ? @plan.compare(compact: screen?) : @plan.print_result }
  end

  def navigate
    loop do
      case menu_choice
      when '1' then new_target
      when '2' then edit_quantity
      when '3' then show_details
      when '4' then return :restart
      when '' then return
      else puts 'Selecciona 1, 2, 3 o 4.'
      end
    end
  end

  def menu_choice
    return page_choice if screen?

    puts '', paint('  ¿Qué deseas hacer?'), '    [1] Modificar objetivo', '    [2] Modificar cantidades',
         '    [3] Ver detalle', '    [4] Nueva simulación', ''
    choice = ask('[Enter/q] Salir · Opción').downcase
    { 's' => '1', 'n' => '' }.fetch(choice, choice)
  rescue EOFError
    ''
  end

  def show_details
    present { @preset ? @plan.details : @plan.print }
  end

  def edit_quantity
    screen(1) if screen?
    list_values(@positions.map { |p| [p.stock, p.quantity] })
    index = row_index(@positions.size)
    @positions[index] = revised_position(@positions[index].stock)
    show_distribution(@positions)
    simulate
  end

  def revised_position(stock)
    step = stock.quantity_increment
    quantity = decimal("Cantidad (paso #{number(step)})") { |n| (n % step).zero? }
    PortfolioManagement::Position.new(stock:, quantity:)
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
