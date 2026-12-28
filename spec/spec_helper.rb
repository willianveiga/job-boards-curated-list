# frozen_string_literal: true

require "simplecov"

SimpleCov.start do
  enable_coverage :branch
  cover "lib/**/*.rb"

  coverage :line, minimum: 100
  coverage :branch, minimum: 100
end

require 'hiring_catalog/url_checker'

RSpec.configure do |config|
  config.disable_monkey_patching!
  config.example_status_persistence_file_path = '.rspec_status'
  config.order = :random
end
