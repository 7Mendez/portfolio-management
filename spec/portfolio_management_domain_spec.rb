# frozen_string_literal: true

RSpec.describe PortfolioManagement do
  it 'rejects a blank update key', case_id: 'PF-12' do
    account = scenario(2)
    expect { account.update_price('', 150) }.to raise_error(PortfolioManagement::ValidationError) do |error|
      expect(error.code).to eq(:invalid_symbol)
    end
    expect(account.current_price('META')).to eq(600)
  end

  it('reads the quote', case_id: 'STK-01') { expect(stock.current_price).to eq(500) }

  it('reads an updated quote', case_id: 'STK-02') do
    account = scenario(4)
    account.update_price('META', 600)
    expect(account.current_price('META')).to eq(600)
  end

  [[10, 500, 5000], ['2.5', 200, 500], [0, 500, 0]].each_with_index do |(qty, price, total), i|
    it "values #{qty} units", case_id: "POS-0#{i + 1}" do
      expect(position(stock('META', price, '0.1'), qty).market_value).to eq(total)
    end
  end
  it('values one position', case_id: 'PF-01') { expect(build([['META', 500, 10, 100]]).total_value).to eq(5000) }
  it('values two', case_id: 'PF-02') { expect(scenario(2).total_value).to eq(10_000) }

  it('values fractions', case_id: 'PF-03') do
    expect(build([['A', 100, '1.5', 50, '0.1'], ['B', 200, '2.5', 50, '0.1']]).total_value).to eq(650)
  end

  it('revalues after update', case_id: 'PF-04') do
    account = build([['META', 100, 10, 100]])
    expect { account.update_price('META', 150) }.to change(account, :total_value).from(1000).to(1500)
  end

  it('values empty holdings', case_id: 'PF-05') { expect(scenario(9).total_value).to eq(0) }

  it('shares input without sharing changes', case_id: 'PF-09') do
    asset = stock('META', 600)
    positions = [position(asset, 5), position(stock('AAPL', 200), 35)]
    targets = [[asset, 30], [stock('AAPL', 200), 70]]
    a, b = Array.new(2) { portfolio(positions, targets) }
    a.update_price('META', 1000)
    expect([asset.current_price, b.current_price('META'), b.total_value,
            plan(b)]).to eq([600, 600, 10_000, expected(12)])
  end

  it('rejects unknown updates atomically', case_id: 'PF-10') do
    account = scenario(2)
    before = Marshal.dump(account)
    expect { account.update_price('NVDA', 150) }.to raise_error(PortfolioManagement::ValidationError) do |e|
      expect([e.code, e.field, e.symbol]).to eq([:unknown_symbol, :symbol, 'NVDA'])
    end
    expect([Marshal.dump(account), account.total_value, plan(account)]).to eq([before, 10_000, expected(2)])
  end

  it('updates target-only quotes', case_id: 'PF-11') do
    account = scenario(4)
    account.update_price('MSFT', 500)
    expect(plan(account)).to eq([[['AAPL', :sell, 5, 1000], ['META', :sell, 2, 1000], ['MSFT', :buy, 4, 2000]], 0, nil])
  end

  [['8.3333', 1, 8], ['8.3333', '0.01', '8.33'], ['8.3333', '0.001', '8.333'], [5, 1, 5],
   ['3.87', '0.25', '3.75']].each_with_index do |(budget, step, units), i|
    it "rounds #{budget} by #{step}", case_id: "PR-0#{i + 1}" do
      asset = stock('A', 1, step)
      actual = PortfolioManagement::Actions::AllocationOptimizer.floor_quantity(decimal(budget), asset)
      expect(actual).to eq(decimal(units))
    end
  end
  it('protects insufficient capital', case_id: 'PR-06') do
    expect(plan(build([['A', 50, 1], ['B', 100, nil, 100]]))).to eq([[], 0, :insufficient_capital])
  end

  it('mixes increments', case_id: 'PR-07') { expect(plan(scenario(11))).to eq(expected(11)) }
  it('keeps the residual', case_id: 'PR-08') { expect(plan(scenario(10))).to eq(expected(10)) }

  it('values decimal prices', case_id: 'PR-09') {
    expect(position(stock('A', '0.10'), 3).market_value).to eq(decimal('0.30'))
  }

  [['1', 3, '0.01', '0.33'], ['0.30', '0.10', 1, 3],
   ['0.299999', '0.10', 1, 2]].each_with_index do |(budget, price, step, qty), i|
    it "honors budget #{budget}", case_id: "PR-#{10 + i}" do
      asset = stock('A', price, step)
      actual = PortfolioManagement::Actions::AllocationOptimizer.floor_quantity(decimal(budget), asset)
      expect(actual).to eq(decimal(qty))
    end
  end
  it('accepts integers', case_id: 'NUM-01') { expect(stock('A', 10).current_price).to eql(decimal(10)) }

  it('accepts decimals', case_id: 'NUM-02') {
    expect(position(stock('A', decimal('0.10')), 3).market_value).to eq(decimal('0.30'))
  }

  it('accepts decimal strings', case_id: 'NUM-03') do
    account = build([['A', '0.10', '2.5', '100', '0.5']])
    expect([account.total_value, plan(account)]).to eq([decimal('0.25'), [[], 0, nil]])
  end

  it('rejects invalid updates', case_id: 'ERR-05') do
    account = scenario(4)
    expect { account.update_price('META', 0) }.to raise_error(PortfolioManagement::ValidationError)
    expect(account.current_price('META')).to eq(500)
  end

  it('propagates unexpected failures', case_id: 'ERR-06') do
    error = RuntimeError.new('fault')
    allow(PortfolioManagement::Actions::RebalancePortfolio).to receive(:call).and_raise(error)
    expect { scenario(2).rebalance }.to(raise_error { |e| expect(e).to equal(error) })
    expect(PortfolioManagement::Actions::RebalancePortfolio).to have_received(:call).once
  end
end
