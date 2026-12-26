# frozen_string_literal: true

require 'portfolio_management'
require_relative 'plan_table'

# Shared prompts for the sample and manual portfolios.
module ConsoleInput
  private

  def ask(prompt)
    print "#{prompt}: "
    $stdout.flush
    $stdin.readline.strip
  end

  def decimal(prompt, default: nil)
    loop do
      text = ask(prompt)
      return default if text.empty? && default

      value = BigDecimal(text) if text.match?(/\A\d+(?:\.\d+)?\z/)
      return value if value && yield(value)

      puts 'Dato inválido. Revisa el rango y usa punto para los decimales.'
    end
  end
end

# Keep the original holdings while the user adjusts the target percentages.
class InteractiveRebalance
  include ConsoleInput

  SAMPLES = { 'AAPL' => 200, 'AMZN' => 100, 'TSLA' => 250, 'META' => 600, 'MSFT' => 400 }.freeze

  def run
    puts 'Reequilibrio de cartera · Simulación sin ejecución de órdenes'
    puts 'Incluye también los activos que deseas comprar. Usa punto decimal y cantidades sin separadores de miles.'
    positions = holdings
    loop do
      simulate(positions)
      break unless change_target?
    end
  rescue EOFError
    puts "\nCaptura cancelada."
  end

  private

  def simulate(positions)
    targets = allocation(positions)
    puts
    PlanTable.new(positions:, target_allocation: targets).print
  end

  def change_target?
    loop do
      answer = ask("\n¿Cambiar la distribución objetivo sobre la cartera original? [s/N]").downcase
      case answer
      when 's', 'sí', 'si' then return true
      when '', 'n', 'no' then return false
      end

      puts 'Escribe s para recalcular o n para terminar.'
    end
  rescue EOFError
    false
  end

  def asset_count
    puts 'Precios ficticios por acción (acciones enteras)'
    SAMPLES.each { |symbol, price| puts format('%<symbol>-5s | %<price>4d', symbol:, price:) }
    prompt = 'Pulsa Enter para usar estos cinco activos o escribe cuántos quieres ingresar manualmente'
    decimal(prompt, default: 0) { |n| n.positive? && n.frac.zero? }.to_i
  end

  def sample_positions
    positions = SAMPLES.map do |symbol, price|
      stock = PortfolioManagement::Stock.new(symbol:, current_price: price)
      quantity = decimal("¿Cuántas acciones de #{symbol} tienes? [Enter = 0]", default: 0) { |n| n.frac.zero? }
      PortfolioManagement::Position.new(stock:, quantity:)
    end
    puts "Valor actual: #{positions.sum(&:market_value).to_s('F').delete_suffix('.0')}"
    positions
  end

  def holdings
    count = asset_count
    return sample_positions if count.zero?

    manual_positions(count)
  end

  def manual_positions(count)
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
    step = decimal('Incremento (Enter para 1, por ejemplo 0.01 para centésimas)', default: BigDecimal(1), &:positive?)
    stock = PortfolioManagement::Stock.new(symbol:, current_price: price, quantity_increment: step)
    quantity = decimal("Acciones actuales (0 si aún no tienes, múltiplo de #{step.to_s('F').sub(/\.0$/, '')})") do |n|
      (n % step).zero?
    end
    PortfolioManagement::Position.new(stock:, quantity:)
  end

  def allocation(positions)
    loop do
      puts "\nDistribución objetivo en porcentajes. Usa 0 para salir de una posición."
      targets = read_weights(positions)
      total = targets.sum(&:last)
      return targets if total == 100

      puts "La suma es #{total.to_s('F')}%. Debe ser 100%. Vuelve a ingresar los porcentajes."
    end
  end

  def read_weights(positions)
    remaining = BigDecimal(100)
    positions.map do |position|
      stock = position.stock
      weight = decimal("#{stock.symbol} (%) [0–#{percent(remaining)}]") { |n| n.between?(0, remaining) }
      remaining -= weight
      puts "Por asignar: #{percent(remaining)}%"
      [stock, weight]
    end
  end

  def percent(value)
    value.to_s('F').delete_suffix('.0')
  end
end

InteractiveRebalance.new.run
