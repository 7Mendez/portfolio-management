# frozen_string_literal: true

require 'rake'

desc 'Run acceptance examples, matrix audit and static analysis'
task :verify do
  sh({ 'VERIFY_MATRIX' => '1' }, 'bundle', 'exec', 'rspec')
  sh({ 'RUBOCOP_CACHE_ROOT' => File.expand_path('tmp/cache', __dir__) }, 'bundle', 'exec', 'rubocop')
end

task default: :verify

def measure(*ids)
  ruby '-Ilib', 'benchmark/scalability.rb', *ids.map(&:to_s)
end

desc 'Portfolio size and allocation scenarios'
task :benchmark do
  measure(1, 2, 3, 4, 9, 10, 11, 12, 13, 14)
end

namespace :benchmark do
  desc 'Sequential batches'
  task(:batch) { measure(6, 7) }
  desc 'Large portfolio and large batch'
  task(:stress) { measure(5, 8) }
end
