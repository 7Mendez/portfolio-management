# frozen_string_literal: true

require_relative '../../examples/logged_request'
RSpec.describe LoggedRequest do
  def perform(number)
    return scenario([1, 6, 10][number - 1]).rebalance if number <= 3
    raise 'Secret123' if number == 6

    build([['Secret123', nil, number == 4 ? 1 : nil, 100]])
  end

  def capture(number)
    events = []
    begin
      described_class.call('opaque', events.method(:push)) { perform(number) }
    rescue PortfolioManagement::ValidationError, RuntimeError
      raise if number <= 3
    end
    expect(events.size).to eq(1)
    JSON.parse(events.first)
  end

  [1, 4, 5].each_with_index do |number, i|
    it "is silent for #{number}", case_id: "LOG-01.#{i + 1}" do
      action = lambda do
        if number == 1
          expect(plan(scenario(2))).to eq(expected(2))
        else
          expect { perform(number) }.to raise_error(PortfolioManagement::ValidationError)
        end
      end
      expect(&action).to output('').to_stdout.and output('').to_stderr
    end
  end

  outcomes = ([%w[INFO completed]] * 3) + ([%w[WARN rejected]] * 2) + [%w[ERROR failed]]
  extras = { 4 => %w[code field], 5 => %w[code field], 6 => %w[error_type] }
  fields = %w[level event request_id timestamp duration_ms]
  %w[02.1 02.2 02.3 03.1 03.2 04].each_with_index do |suffix, i|
    number = i + 1
    it "reports request #{number}", case_id: "LOG-#{suffix}" do
      level, event = outcomes.fetch(i)
      record = capture(number)
      expect(record.values_at('level', 'event')).to eq([level, "rebalance.#{event}"])
      expect(record.values_at('code', 'field')).to eq(%w[invalid_price current_price]) if level == 'WARN'
      expect(record['error_type']).to eq('RuntimeError') if level == 'ERROR'
    end

    it "restricts fields for #{number}", case_id: "LOG-05.#{number}" do
      record = capture(number)
      extra = extras.fetch(number, [])
      expect(record.keys).to match_array(fields + extra)
      expect(record['duration_ms']).to be >= 0
      expect(record['request_id']).to eq('opaque')
      expect(Time.iso8601(record['timestamp'])).to be_utc
      expect(record.to_s).not_to match(/Secret123|META|CASHCO/)
    end
  end
  it('returns the result on log failure', case_id: 'LOG-06.1') do
    expect(described_class.call('id', proc { raise IOError }) { plan(scenario(2)) }).to eq(expected(2))
  end

  it('preserves failures on log failure', case_id: 'LOG-06.2') do
    error = RuntimeError.new('private')
    expect { described_class.call('id', proc { raise IOError }) { raise error } }.to(raise_error do |e|
      expect(e).to equal(error)
    end)
  end
end
