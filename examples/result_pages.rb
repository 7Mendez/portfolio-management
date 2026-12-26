# frozen_string_literal: true

# Collect only the view's lines, preserving terminal width and color detection.
module ResultLines
  def render_lines
    @lines = []
    yield
    @lines
  ensure
    @lines = nil
  end

  private

  def puts(*values)
    return super unless @lines

    (values.empty? ? [''] : values.flatten).each { |value| @lines.concat("#{value}\n".lines(chomp: true)) }
  end
end

# Keep the shell's scrollback intact while navigating the simulator.
module ResultPages
  private

  def fullscreen
    active = screen?
    print "\e[?1049h" if active
    yield
  ensure
    print "\e[?1049l" if active
  end

  def present(plan, &)
    @page = 0
    return yield unless screen?

    @results = plan.render_lines(&)
  end

  def page_size
    height = $stdout.winsize.first
    [(height.positive? ? height : 24) - 9, 1].max
  end

  # Keep each table or group of instructions together whenever it fits.
  def paginate(lines, size)
    pages = [[]]
    lines.chunk(&:empty?).each do |blank, block|
      next if blank

      append_block(pages, block, size)
    end
    pages
  end

  def append_block(pages, block, size)
    pages << [] if pages.last.any? && pages.last.size + block.size + 1 > size
    pages.last << '' if pages.last.any?
    fill_pages(pages, block, size)
  end

  def fill_pages(pages, block, size)
    block.each do |line|
      pages << [] if pages.last.size == size
      pages.last << line
    end
  end

  def retry_target?
    loop do
      case result_choice
      when 's', 'sí', 'si' then return true
      when '', 'n', 'no', 'q' then return false
      when '>' then @page += 1
      when '<' then @page -= 1
      end
    end
  rescue EOFError
    false
  end

  def result_choice
    draw_page(paginated_results) if screen?
    puts
    ask('¿Probar otro objetivo? [s/N]').downcase
  end

  def paginated_results
    pages = paginate(@results, page_size)
    @page = @page.clamp(0, pages.size - 1)
    pages
  end

  def draw_page(pages)
    screen(3)
    puts paint("  Capital total    #{money(@positions.sum(&:market_value))}", :strong)
    page = pages.fetch(@page)
    puts if page.size < page_size
    puts page
    puts paint("  #{@page + 1}/#{pages.size}   [<] Anterior  [>] Siguiente") if pages.size > 1
  end
end
