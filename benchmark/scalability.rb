# frozen_string_literal: true

require_relative 'support/portfolio_generator'
require_relative '../examples/logged_request'
require 'benchmark'
require 'fileutils'

# Inputs and per-symbol verification are outside the measured interval.
module Measurements
  def self.sample(inputs)
    before = GC.stat
    output = nil
    seconds = Benchmark.realtime { output = inputs.map { |row| row.account.rebalance } }
    after = GC.stat
    output.each_with_index { |result, i| inputs[i].verify(result) }
    stats(seconds, before, after)
  end

  def self.stats(seconds, before, after)
    [seconds, after[:total_allocated_objects] - before[:total_allocated_objects], after[:count] - before[:count]]
  end

  def self.events(account)
    events = []
    LoggedRequest.call('benchmark', events.method(:push)) { account.rebalance }
    raise 'event shape' unless events.size == 1 && JSON.parse(events.first).keys.sort == %w[duration_ms event level
                                                                                            request_id timestamp]
  end

  def self.run(mode, count, size)
    inputs = Array.new(count) { |i| PortfolioGenerator.new.prepare(mode, size, i) }
    events(inputs.first.account) if [1, 5].include?(mode)
    stress = [5, 8].include?(mode)
    (stress ? 1 : 3).times { sample(inputs) }
    results = Array.new(stress ? 5 : 30) { sample(inputs) }
    File.write(format('tmp/perf-%02d.json', mode), JSON.generate(results))
    report(mode, count, results)
  end

  def self.report(mode, count, results)
    times, objects, collections = results.transpose
    times.sort!
    rate = (count * times.size / times.sum).round(2)
    row = [format('PERF-%02d', mode), *latency(times), rate, objects.sum / count / times.size, collections.sum]
    puts "| #{row.join(' | ')} |"
  end

  def self.latency(times)
    middle = times.size / 2
    median = (times[(times.size - 1) / 2] + times[middle]) * 500
    [median.round(4), times.size < 30 ? '-' : (times[28] * 1000).round(4)]
  end
end

if $PROGRAM_NAME == __FILE__
  FileUtils.mkdir_p('tmp')
  $stdout.sync = true
  batches = { 6 => [100, 10], 7 => [1000, 20], 8 => [10_000, 20] }
  ARGV.map(&:to_i).each do |mode|
    count, size = batches.fetch(mode) { [1, mode <= 5 ? 10**mode : 1000] }
    Measurements.run(mode, count, size)
  end
end
