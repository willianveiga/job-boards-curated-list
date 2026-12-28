# frozen_string_literal: true

require_relative "errors"

module HiringCatalog
  class Catalog
    def initialize(data)
      @job_board = data.fetch("job_board")
    end

    def sites
      companies.map do |company|
        {
          "name" => company,
          "url" => url_for(company)
        }
      end
    end

    def add(companies)
      company_list.concat(companies)
      company_list.map! { |company| normalize(company) }
      company_list.uniq!
      company_list.sort!
    end

    def remove(companies)
      normalized = companies.map { |company| normalize(company) }
      missing = normalized - self.companies
      raise UnknownCompaniesError, "Unknown company handle(s): #{missing.join(', ')}" unless missing.empty?

      company_list.reject! { |company| normalized.include?(normalize(company)) }
    end

    def companies
      company_list.map { |company| normalize(company) }.uniq.sort
    end

    def to_h
      { "job_board" => metadata.merge("companies" => companies) }
    end

    private

    def base_url
      @job_board.fetch("base_url").delete_suffix("/")
    end

    def url_for(company)
      @job_board.fetch("url_template")
        .gsub("{base_url}", base_url)
        .gsub("{company}", company)
    end

    def metadata
      @job_board.slice("name", "base_url", "url_template")
    end

    def company_list
      @job_board.fetch("companies")
    end

    def normalize(company)
      normalized = company.strip.downcase
      raise InvalidCompanyError, "Company handle cannot be blank" if normalized.empty?

      normalized
    end
  end
end
