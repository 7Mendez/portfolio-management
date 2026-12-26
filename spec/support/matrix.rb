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

  def self.expected
    rows = File.read('docs/test-matrix.md', encoding: 'UTF-8').scan(/^\| ((?!DOC-)[A-Z]+-[\d.]+) \|/).flatten
    pairs = GROUPS.flat_map do |control, pattern|
      rows.grep(pattern).map { |id| "#{control}/#{id}" }
    end
    (rows - GROUPS.keys) + pairs
  end

  def self.verify!
    return puts "Matrix: #{@actual.size} checks verified" if expected.sort == @actual.sort

    raise "Missing #{expected - @actual}, unknown #{@actual - expected}, duplicates #{@actual.tally.select do |_, n|
      n > 1
    end}"
  end
end
