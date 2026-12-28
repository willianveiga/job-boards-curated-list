# frozen_string_literal: true

module HiringCatalog
  class Error < StandardError; end
  class UnsupportedJobBoardError < Error; end
  class InvalidCompanyError < Error; end
  class UnknownCompaniesError < Error; end
end
