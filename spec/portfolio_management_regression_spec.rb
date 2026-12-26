# frozen_string_literal: true

RSpec.describe PortfolioManagement do
  def check_error(code, field, &operation)
    expect(&operation).to raise_error(PortfolioManagement::ValidationError) do |error|
      expect([error.code, error.field]).to eq([code, field])
    end
  end

  [
    [:invalid_positions, -> {}],
    [:invalid_positions, -> { {} }],
    [:invalid_position, -> { [nil] }],
    [:invalid_position, -> { [stock] }]
  ].each_with_index do |(code, input), index|
    it "validates positions variant #{index}", case_id: "INP-0#{index + 1}" do
      check_error(code, :positions) { portfolio(instance_exec(&input), [[stock, 100]]) }
    end
  end

  [
    [:invalid_target_allocation, -> {}],
    [:invalid_target_allocation, -> { { stock => 100 } }],
    [:invalid_target_entry, -> { [nil] }],
    [:invalid_target_entry, -> { [[stock]] }],
    [:invalid_target_entry, -> { [[stock, 100, 10]] }],
    [:invalid_stock, -> { [[nil, 100]] }],
    [:invalid_stock, -> { [['META', 100]] }]
  ].each_with_index do |(code, input), index|
    it "validates target variant #{index}", case_id: format('INP-%02d', index + 5) do
      field = code == :invalid_stock ? :stock : :target_allocation
      check_error(code, field) { portfolio([], instance_exec(&input)) }
    end
  end

  it 'requires a Stock for each Position', case_id: 'INP-12' do
    check_error(:invalid_stock, :stock) { position(nil, 1) }
  end

  context 'with a host precision of three digits' do
    around do |example|
      BigDecimal.save_limit do
        BigDecimal.limit(3)
        example.run
      end
    end

    it 'values a single holding exactly', case_id: 'DEC-01' do
      expect(position(stock('A', 1), 1234).market_value).to eq(1234)
      expect(BigDecimal.limit).to eq(3)
    end

    it 'preserves the entire portfolio value', case_id: 'DEC-02' do
      expect(build([['A', 1, 1236, 100]]).total_value).to eq(1236)
      expect(BigDecimal.limit).to eq(3)
    end

    [1234, 1236].each_with_index do |units, index|
      it "moves exactly #{units} units", case_id: "DEC-0#{index + 3}" do
        account = build([['A', 1, units], ['B', 1, nil, 100]])
        expect(plan(account)).to eq([[['A', :sell, units, units], ['B', :buy, units, units]], 0, nil])
        expect(BigDecimal.limit).to eq(3)
      end
    end

    [['99.999'], %w[50.01 50.01]].each_with_index do |weights, index|
      it "rejects #{weights}", case_id: "DEC-0#{index + 5}" do
        targets = weights.each_with_index.map { |weight, i| [stock(i.to_s, 1), weight] }
        check_error(:invalid_allocation_total, :target_allocation) { portfolio([], targets) }
        expect(BigDecimal.limit).to eq(3)
      end
    end

    it 'accepts three exact decimal weights', case_id: 'DEC-07' do
      expect(build([['A', 1, 1, '33.33'], ['B', 1, 1, '33.33'], ['C', 1, 1, '33.34']]).total_value).to eq(3)
      expect(BigDecimal.limit).to eq(3)
    end
  end
end
