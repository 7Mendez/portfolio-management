# frozen_string_literal: true

RSpec.describe PortfolioManagement do
  def reprice(account, number)
    return unless [16, 17].include?(number)

    account.update_price('META', 1000)
    expect(account.total_value).to eq(12_000)
    return unless number == 17

    check_previous(account)
  end

  def check_previous(account)
    previous = account.rebalance
    account.update_price('META', 600)
    expect(previous.trades.map(&:amount).sort).to eq([1400, 2000])
    expect(previous.remaining_cash).to eq(600)
  end

  def check_controls(id, number, trades, cash)
    expect(trades).to all(satisfy { |_, _, q, a| q.positive? && a.positive? })
    MatrixAudit.record("INV-05/#{id}")
    check_cash(id, trades, cash)
    check_sales(id, number, trades)
    check_unique(id, trades)
  end

  def check_unique(id, trades)
    expect(trades.map(&:first).uniq.size).to eq(trades.size)
    MatrixAudit.record("INV-09/#{id}")
  end

  def check_cash(id, trades, cash)
    expect(trades.sum { |_, s, _, a| s == :buy ? -a : a }).to eq(cash)
    expect(cash).to be >= 0
    MatrixAudit.record("INV-06/#{id}")
  end

  def check_sales(id, number, trades)
    held = rows(number).to_h { |s, _, q| [s, q || 0] }
    trades.each { |s, side, q| expect(q).to be <= held.fetch(s) if side == :sell }
    MatrixAudit.record("INV-07/#{id}")
  end

  Scenarios::CASES.each_key do |number|
    id = format('RB-%02d', number)
    it "matches #{id}", case_id: id do
      account = scenario(number)
      reprice(account, number)
      actual = plan(account)
      expect(actual).to eq(expected(number))
      check_controls(id, number, *actual.first(2))
    end
  end

  it 'preserves capital', case_id: 'INV-01' do
    result = scenario(11).rebalance
    expect(result.trades.select { |t| t.side == :buy }.sum(&:amount) + result.remaining_cash).to eq(10_000)
  end

  it 'preserves inputs', case_id: 'INV-02' do
    account = scenario(6)
    before = Marshal.dump(account)
    account.rebalance
    expect(Marshal.dump(account)).to eq(before)
  end

  it 'repeats without consuming cash', case_id: 'INV-03' do
    account = scenario(10)
    expect([plan(account), plan(account)]).to eq([expected(10)] * 2)
  end

  it 'settles the exact plan', case_id: 'INV-04' do
    data = rows(2)
    scenario(2).rebalance.trades.each do |trade|
      row = data.find { |r| r.first == trade.symbol }
      row[2] += trade.side == :buy ? trade.quantity : -trade.quantity
    end
    expect(plan(build(data))).to eq([[], 0, nil])
  end

  it 'ignores order', case_id: 'INV-08' do
    expect(plan(build(rows(6).reverse))).to eq(expected(6))
  end

  it 'breaks rescue ties independently of input order', case_id: 'INV-11' do
    expect(plan(build(rows(21).reverse))).to eq(expected(21))
  end

  it 'isolates users', case_id: 'INV-10' do
    first = scenario(2)
    expect([plan(first), plan(scenario(3)), plan(first)]).to eq([expected(2), expected(3), expected(2)])
  end
end
