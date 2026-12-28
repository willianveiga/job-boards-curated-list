# frozen_string_literal: true

require 'stringio'
require 'hiring_catalog/failure_reporter'

RSpec.describe HiringCatalog::FailureReporter do
  subject(:reporter) { described_class.new(job_board: 'ashby', io: output) }

  let(:output) { StringIO.new }
  let(:failures) do
    [
      { 'name' => 'allara', 'url' => 'https://jobs.ashbyhq.com/allara', 'status' => 404, 'attempts' => 3 },
      { 'name' => 'clay', 'url' => 'https://jobs.ashbyhq.com/clay', 'error' => 'timed out', 'attempts' => 3 }
    ]
  end

  it 'prints all details followed by one complete removal command' do
    reporter.report(failures)

    expect(output.string).to end_with("Suggested removal: bin/maintain_companies ashby remove allara\n")
    expect(output.string).to include('URL: https://jobs.ashbyhq.com/allara', 'Reason: 404')
    expect(output.string).to include('URL: https://jobs.ashbyhq.com/clay', 'Reason: timed out')
  end

  it 'prints nothing when there are no failures' do
    reporter.report([])

    expect(output.string).to be_empty
  end

  it 'does not suggest removal before a not-found response is retried' do
    failures.first['attempts'] = 1

    reporter.report(failures)

    expect(output.string).not_to include('Suggested removal:')
  end
end
