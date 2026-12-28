# frozen_string_literal: true

require_relative "errors"

module HiringCatalog
  class Registry
    DATA_DIRECTORY = File.expand_path("../../data", __dir__)
    JOB_BOARDS = {
      "ashby" => File.join(DATA_DIRECTORY, "ashby.json")
    }.freeze

    def self.fetch(name)
      JOB_BOARDS.fetch(name)
    rescue KeyError
      raise UnsupportedJobBoardError, "Unsupported job board: #{name}"
    end
  end
end
