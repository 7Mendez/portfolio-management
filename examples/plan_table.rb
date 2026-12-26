# frozen_string_literal: true

# Console formatting stays outside the library. Both examples use whole monetary amounts.
module PlanTable
  ROW = '%-8s | %-9s | %9s | %8s | %9s'

  HEADER = format(ROW, 'Activo', 'Operación', 'Acciones', 'Precio', 'Importe').freeze

  def self.print(account)
    plan = account.rebalance
    puts "Valor de la cartera: #{number(account.total_value)}"
    puts HEADER, '-' * HEADER.length
    plan.trades.each { |trade| puts row(trade, account.current_price(trade.symbol)) }
    puts "Efectivo restante: #{number(plan.remaining_cash)}"
  end

  def self.row(trade, price)
    action = trade.side == :sell ? 'Vender' : 'Comprar'
    format(ROW, trade.symbol, action, number(trade.quantity), number(price), number(trade.amount))
  end

  def self.number(value)
    BigDecimal(value).to_s('F').delete_suffix('.0')
  end
end
