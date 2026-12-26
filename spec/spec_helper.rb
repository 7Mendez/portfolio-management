# frozen_string_literal: true

require 'simplecov'
SimpleCov.start do
  enable_coverage :branch
  track_files 'lib/**/*.rb'
  add_filter '/spec/'
end
require 'bigdecimal'
require 'portfolio_management'
require_relative 'support/matrix'
require_relative 'support/fixtures'

RSpec.configure do |config|
  config.include Fixtures
  config.order = :random
  config.after do |example|
    MatrixAudit.record(example.metadata.fetch(:case_id)) unless example.exception || example.pending?
  end
  config.after(:suite) { MatrixAudit.verify! if ENV['VERIFY_MATRIX'] }
end
