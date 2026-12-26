# frozen_string_literal: true

# Expand shared controls separately from case IDs, as required by the acceptance matrix.
module MatrixAudit
  GROUPS = {
    'ERR-01' => /\A(?:STK-0[3-7]|PF-08)/,
    'ERR-02' => /\APOS-0[45]/,
    'ERR-03' => /\APF-0[67]/,
    'ERR-04' => /\AAL-(?:0[34569]|10|12|13)/,
    'INV-05' => /^RB-/, 'INV-06' => /^RB-/, 'INV-07' => /^RB-/, 'INV-09' => /^RB-/
  }.freeze
  @actual = []

  def self.record(id)
    @actual << id
  end

  def self.validate_rows!(rows)
    missing = GROUPS.keys - rows
    duplicates = rows.tally.select { |_, count| count > 1 }.keys
    return if missing.empty? && duplicates.empty?

    raise "Missing shared controls #{missing}, duplicates #{duplicates}"
  end

  def self.expected(markdown = File.read('docs/test-matrix.md', encoding: 'UTF-8'))
    rows = markdown.scan(/^\| ((?!DOC-)[A-Z]+-[\d.]+) \|/).flatten
    validate_rows!(rows)
    pairs = GROUPS.flat_map do |control, pattern|
      rows.grep(pattern).map { |id| "#{control}/#{id}" }
    end
    (rows - GROUPS.keys) + pairs
  end

  def self.verify!
    required = expected
    return puts "Matrix: #{@actual.size} checks verified" if required.sort == @actual.sort

    raise "Missing #{required - @actual}, unknown #{@actual - required}, duplicates #{@actual.tally.select do |_, n|
      n > 1
    end}"
  end
end
