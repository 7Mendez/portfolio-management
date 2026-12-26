# frozen_string_literal: true

require 'portfolio_management'
require_relative 'plan_table'

# Keep the original holdings while the user adjusts the target percentages.
class InteractiveRebalance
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

  def asset_count
    decimal('Número de activos distintos') { |n| n.positive? && n.frac.zero? }.to_i
  end

  def holdings
    entries = {}
    count = asset_count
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
