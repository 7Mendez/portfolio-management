# frozen_string_literal: true

require 'io/console'
require 'io/wait'

# Read without terminal echo so scroll events never appear in the prompt.
module TerminalInput
  private

  def read_answer
    return $stdin.readline.scrub.strip unless $stdin.tty?

    $stdin.raw { read_keys }
  end

  def read_keys
    buffer = +''
    while (key = $stdin.getc)
      key = key.scrub
      return buffer.strip if key.match?(/[\r\n]/)

      handle_key(key, buffer)
      $stdout.flush
    end
    raise EOFError
  end

  def handle_key(key, buffer)
    case key
    when "\e" then discard_escape
    when "\u0003" then raise Interrupt
    when "\u0004" then raise EOFError
    when "\b", "\u007f"
      print "\b \b" if buffer.slice!(-1)
    when /[[:print:]]/
      buffer << key
      print key
    end
  end

  # A wheel may send cursor keys, SGR mouse reports or legacy X10 coordinates.
  def discard_escape
    prefix = escape_byte
    return unless ['[', 'O'].include?(prefix)

    byte = escape_byte
    return 3.times { escape_byte } if prefix == '[' && byte == 'M'

    byte = escape_byte while byte&.between?(' ', '?')
  end

  def escape_byte
    $stdin.getbyte&.chr if $stdin.wait_readable(0.1)
  end
end
