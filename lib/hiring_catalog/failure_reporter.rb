# frozen_string_literal: true

module HiringCatalog
  class FailureReporter
    REMOVABLE_STATUSES = [ 404, 410 ].freeze

    def initialize(job_board:, io: $stderr)
      @job_board = job_board
      @io = io
    end

    def report(failures)
      failures.each { |failure| report_failure(failure) }
      removable = failures.select do |failure|
        REMOVABLE_STATUSES.include?(failure["status"]) && failure.fetch("attempts", 0) > 1
      end
      report_removal(removable) unless removable.empty?
    end

    private

    def report_failure(failure)
      detail = failure["status"] || failure["error"]
      @io.puts <<~MESSAGE
        FAILED: #{failure['name']}
        URL: #{failure['url']}
        Reason: #{detail}
      MESSAGE
    end

    def report_removal(failures)
      handles = failures.map { |failure| failure["name"] }.join(" ")
      @io.puts "Suggested removal: bin/maintain_companies #{@job_board} remove #{handles}"
    end
  end
end
