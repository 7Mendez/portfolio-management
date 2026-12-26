# frozen_string_literal: true

require 'io/console'

# Styling is optional. Keep redirected output readable in logs and scripts.
module Terminal
  COLORS = { accent: '1;36', strong: '1', muted: '2', buy: '1;32', sell: '1;33', error: '1;31' }.freeze

  private

  def paint(text, style = :accent)
    return text unless $stdout.tty? && ENV['TERM'] != 'dumb' && !ENV.key?('NO_COLOR')

    "\e[#{COLORS.fetch(style)}m#{text}\e[0m"
  end

  def columns
    width = $stdout.tty? ? $stdout.winsize.last : ENV['COLUMNS'].to_i
    width.positive? ? [width, 76].min : 76
  rescue SystemCallError
    76
  end

  def section(title)
    puts
    puts paint(title), paint('─' * columns, :muted)
  end

  def table(title, headers, rows)
    section(title)
    widths = [headers, *rows].transpose.map { |column| column.map(&:length).max }
    return cards(headers, rows) if widths.sum + (3 * (headers.size - 1)) > columns

    grid(headers, rows, widths)
  end

  def grid(headers, rows, widths)
    template = widths.map { |width| "%#{width}s" }.join(' | ').sub('%', '%-')
    puts paint(format(template, *headers), :strong)
    puts paint(widths.map { |width| '─' * width }.join('─┼─'), :muted)
    rows.each { |row| puts highlight(format(template, *row), row[1]) }
  end

  def cards(headers, rows)
    rows.each do |row|
      puts paint(row.first, :strong)
      headers.zip(row).drop(1).each do |label, value|
        puts highlight("  #{label}: #{value}", value)
      end
    end
  end

  def highlight(line, action)
    case action
    when 'Comprar' then paint(line, :buy)
    when 'Vender' then paint(line, :sell)
    else line
    end
  end
end
