# frozen_string_literal: true

require_relative '../examples/logged_request'

RSpec.describe PortfolioManagement do
  let(:damaged) { (+"\xff").force_encoding(Encoding::UTF_8) }
  let(:account) { scenario(2) }

  def check_error(code, field, &operation)
    expect(&operation).to raise_error(PortfolioManagement::ValidationError) do |error|
      expect([error.code, error.field]).to eq([code, field])
    end
  end

  it 'rejects malformed symbols during construction', case_id: 'ENC-01' do
    check_error(:invalid_symbol, :symbol) { stock(damaged) }
  end

  it 'rejects malformed symbols during lookup', case_id: 'ENC-02' do
    check_error(:invalid_symbol, :symbol) { account.current_price(damaged) }
  end

  it 'rejects malformed update keys', case_id: 'ENC-03' do
    check_error(:invalid_symbol, :symbol) { account.update_price(damaged, 10) }
    expect(account.current_price('META')).to eq(600)
  end

  it 'rejects bad quotes without logging the input or losing the last price', case_id: 'ENC-04' do
    events = []
    check_error(:invalid_price, :current_price) do
      LoggedRequest.call('opaque', events.method(:push)) { account.update_price('META', damaged) }
    end
    expect(account.current_price('META')).to eq(600)
    expect(events.size).to eq(1)
    record = JSON.parse(events.fetch(0))
    expect(record.keys).to match_array(%w[level event timestamp duration_ms request_id code field])
    expect(record.values_at('level', 'event', 'code',
                            'field')).to eq(%w[WARN rebalance.rejected invalid_price current_price])
  end

  it 'rejects malformed increments', case_id: 'ENC-05' do
    check_error(:invalid_increment, :quantity_increment) { stock('META', 500, damaged) }
  end

  it 'rejects malformed quantities', case_id: 'ENC-06' do
    check_error(:invalid_quantity, :quantity) { position(stock, damaged) }
  end

  it 'rejects malformed weights', case_id: 'ENC-07' do
    check_error(:invalid_weight, :target_allocation) { portfolio([], [[stock, damaged]]) }
  end

  it 'rejects incompatible decimal encodings', case_id: 'ENC-08' do
    check_error(:invalid_price, :current_price) { stock('META', '10'.encode('UTF-16LE')) }
  end

  it 'rejects non-text bytes as symbols', case_id: 'ENC-09' do
    check_error(:invalid_symbol, :symbol) { stock(damaged.b) }
  end

  it 'preserves valid Unicode and ASCII input', case_id: 'ENC-10' do
    asset = stock("A\u00d1O", '10.25'.encode('US-ASCII'))
    expect([asset.symbol, asset.current_price]).to eq(["A\u00d1O", decimal('10.25')])
  end
end
