# frozen_string_literal: true

require 'json'
require 'time'
require 'portfolio_management'

# Application boundary. Pass a trusted opaque request ID and a callable log sink.
module LoggedRequest
  def self.call(id, sink)
    started = clock
    result = yield
    emit(sink, id, started, 'completed', level: 'INFO')
    result
  rescue PortfolioManagement::ValidationError => e
    emit(sink, id, started, 'rejected', level: 'WARN', code: e.code, field: e.field)
    raise
  rescue StandardError => e
    emit(sink, id, started, 'failed', level: 'ERROR', error_type: e.class.name)
    raise
  end

  def self.clock
    Process.clock_gettime(Process::CLOCK_MONOTONIC)
  end

  def self.emit(sink, id, started, event, **details)
    payload = { request_id: id, event: "rebalance.#{event}", timestamp: Time.now.utc.iso8601,
                duration_ms: (clock - started) * 1000, **details }
    sink.call(JSON.generate(payload))
  rescue StandardError
    # A failed sink must never mask the original outcome.
    nil
  end
end
