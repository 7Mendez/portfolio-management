# frozen_string_literal: true

RSpec.describe PortfolioManagement do
  invalid = [nil, BigDecimal('NaN'), BigDecimal('Infinity'), BigDecimal('-Infinity')]
  prices = { 'STK-03' => 0, 'STK-04' => -100, 'NUM-04' => 10.0, 'NUM-08' => '10,25', 'NUM-09' => '10abc' }
  invalid.each_with_index { |v, i| prices["STK-05.#{i + 1}"] = v }

  def check_error(code, field, symbol = 'META', &operation)
    expect(&operation).to raise_error(PortfolioManagement::ValidationError) do |error|
      expect([error.code, error.field, error.symbol]).to eq([code, field, symbol])
    end
  end

  prices.each do |id, value|
    it "rejects price #{value.inspect}", case_id: id do
      check_error(:invalid_price, :current_price) { stock('META', value) }
      MatrixAudit.record("ERR-01/#{id}") if id.start_with?('STK')
    end
  end

  [0, -1, *invalid, 0.5].each_with_index do |value, i|
    id = i == 6 ? 'NUM-06' : "STK-06.#{i + 1}"
    it "rejects increment #{value.inspect}", case_id: id do
      check_error(:invalid_increment, :quantity_increment) { stock('META', 500, value) }
      MatrixAudit.record("ERR-01/#{id}") if i < 6
    end
  end

  ['', '  ', nil].each_with_index do |value, i|
    id = "STK-07.#{i + 1}"
    it "rejects symbol #{value.inspect}", case_id: id do
      check_error(:invalid_symbol, :symbol, nil) { stock(value) }
      MatrixAudit.record("ERR-01/#{id}")
    end
  end

  quantity_ids = { 5 => 'NUM-05', 6 => 'POS-05' }
  [-5, *invalid, 2.5, '1.3'].each_with_index do |value, i|
    id = quantity_ids.fetch(i, "POS-04.#{i + 1}")
    it "rejects quantity #{value.inspect}", case_id: id do
      code = i == 6 ? :incompatible_quantity : :invalid_quantity
      check_error(code, :quantity) { position(stock('META', 500, '0.25'), value) }
      MatrixAudit.record("ERR-02/#{id}") unless i == 5
    end
  end

  [%w[META], %w[NVDA]].flatten.each_with_index do |symbol, i|
    id = "PF-08.#{i + 1}"
    it "rejects missing quote for #{symbol}", case_id: id do
      check_error(:invalid_price, :current_price, symbol) { build([[symbol, nil, i.zero? ? 1 : nil, 100]]) }
      MatrixAudit.record("ERR-01/#{id}")
    end
  end

  it 'rejects duplicate holdings', case_id: 'PF-06' do
    check_error(:duplicate_position, :positions) { build([['META', 500, 1, 100], ['META', 500, 2]]) }
    MatrixAudit.record('ERR-03/PF-06')
  end

  [[600, 1], [500, '0.01']].each_with_index do |(price, step), i|
    id = "PF-07.#{i + 1}"
    it "rejects conflicting asset #{i}", case_id: id do
      check_error(:conflicting_stock, :stock) { portfolio([position(stock, 1)], [[stock('META', price, step), 100]]) }
      MatrixAudit.record("ERR-03/#{id}")
    end
  end

  it 'rejects duplicate weights before indexing', case_id: 'AL-11' do
    check_error(:duplicate_target, :target_allocation) { portfolio([], [[stock, 40], [stock, 60]]) }
  end

  { 1 => [40, 60], 2 => [100], 7 => %w[33.33 33.33 33.34], 8 => [100, 0] }.each do |n, weights|
    it "accepts #{weights}", case_id: format('AL-%02d', n) do
      expect(portfolio([], targets(weights)).total_value).to eq(0)
    end
  end

  def targets(weights)
    weights.zip(%w[META AAPL MSFT]).map { |w, s| [stock(s), w] }.take(weights.size)
  end

  { 3 => [40, 30], 4 => [60, 70], 6 => [], 9 => ['99.999'] }.each do |n, weights|
    id = format('AL-%02d', n)
    it "rejects total #{weights}", case_id: id do
      check_error(:invalid_allocation_total, :target_allocation, nil) { portfolio([], targets(weights)) }
      MatrixAudit.record("ERR-04/#{id}")
    end
  end

  weights = { 'AL-05' => [-20, 120], 'AL-12' => [101], 'AL-13' => [-1], 'NUM-07' => [100.0] }
  invalid.each_with_index { |v, i| weights["AL-10.#{i + 1}"] = [v] }
  weights.each do |id, values|
    it "rejects weight #{values}", case_id: id do
      check_error(:invalid_weight, :target_allocation) { portfolio([], targets(values)) }
      MatrixAudit.record("ERR-04/#{id}") unless id == 'NUM-07'
    end
  end
end
