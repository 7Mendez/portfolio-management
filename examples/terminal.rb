# frozen_string_literal: true

require 'io/console'

# Styling is optional. Keep redirected output readable in logs and scripts.
module Terminal
  COLORS = { accent: '1;36', strong: '1', muted: '2', buy: '1;32', sell: '1;33', error: '1;31' }.freeze

  INDENT = '    '

  private

  def weight(value, total)
    return '—' if total.zero?

    "#{number((value * 100 / total).round(2))}%"
  end

  def money(value)
    integer, fraction = number(value).split('.')
    grouped = integer.reverse.scan(/.{1,3}/).join(',').reverse
    "#{grouped}.#{fraction.to_s.ljust(2, '0')}"
  end

  def number(value)
    BigDecimal(value).to_s('F').delete_suffix('.0')
  end

  def paint(text, style = :accent)
    return text if ENV.key?('PLAIN')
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
    puts paint(title)
    puts paint('─' * columns, :muted) unless ENV.key?('PLAIN')
  end

  def table(title, headers, rows, spaced: false)
    puts "\n  #{paint(title)}"
    puts unless @lines
    widths = [headers, *rows].transpose.map { |column| column.map(&:length).max }
    gap = column_gap(widths) unless ENV.key?('PLAIN')
    return cards(headers, rows) unless gap

    grid(headers, rows, widths, gap, spaced)
  end

  def column_gap(widths)
    available = columns - INDENT.size - widths.sum
    ['  |  ', ' | '].find { |gap| gap.size * (widths.size - 1) <= available }
  end

  def table_line(text)
    puts INDENT + text
  end

  def grid(headers, rows, widths, gap, spaced)
    template = widths.map { |width| "%#{width}s" }.join(gap).sub('%', '%-')
    heading = format(template, *headers)
    table_line paint(heading, :strong)
    table_line paint(heading.gsub(/[^|]/, '─').tr('|', '┼'), :muted)
    draw_rows(template, rows, spaced)
  end

  def draw_rows(template, rows, spaced)
    rows.each_with_index do |row, index|
      table_line('') if spaced && index.positive?
      table_line highlight(format(template, *row), row[1])
    end
  end

  def cards(headers, rows)
    rows.each_with_index do |row, index|
      puts if index.positive?
      table_line paint(row.first, :strong)
      headers.zip(row).drop(1).each do |label, value|
        table_line highlight("  #{label}: #{value}", value)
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
