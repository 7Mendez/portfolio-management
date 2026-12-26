# frozen_string_literal: true

RSpec.describe MatrixAudit do
  let(:matrix) { File.read('docs/test-matrix.md', encoding: 'UTF-8') }

  it 'rejects a missing shared control', case_id: 'MAT-01' do
    incomplete = matrix.lines.reject { |line| line.start_with?('| INV-05 |') }.join
    expect { described_class.expected(incomplete) }.to raise_error(RuntimeError, /Missing.*INV-05/)
  end

  it 'rejects a repeated shared control', case_id: 'MAT-02' do
    duplicate = matrix.lines.find { |line| line.start_with?('| ERR-01 |') }
    expect { described_class.expected(matrix + duplicate) }.to raise_error(RuntimeError, /duplicates.*ERR-01/)
  end
end
