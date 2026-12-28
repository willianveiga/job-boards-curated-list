# frozen_string_literal: true

require 'rspec/core/rake_task'
require 'rubocop/rake_task'

RSpec::Core::RakeTask.new(:spec)
RuboCop::RakeTask.new(:rubocop) do |task|
  task.options = [ '--no-parallel', '--cache-root', '.rubocop_cache' ]
end

task default: %i[rubocop spec]
