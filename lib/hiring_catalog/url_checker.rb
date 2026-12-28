# frozen_string_literal: true

require "net/http"
require "uri"

module HiringCatalog
  class UrlChecker
    DEFAULT_TIMEOUT = 10
    DEFAULT_DELAY = 2.0
    MAX_RETRIES = 2
    MAX_REDIRECTS = 3
    RETRYABLE_STATUSES = [ 404, 408, 410, 425, 429, 500, 502, 503, 504 ].freeze
    USER_AGENT = "job-boards-curated-list/1.0"

    def initialize(timeout: DEFAULT_TIMEOUT, sleeper: Kernel)
      @timeout = timeout
      @sleeper = sleeper
    end

    def check(site)
      uri = URI(site.fetch("url"))
      with_retries(site) { request(uri) }
    end

    def check_all(sites, delay: DEFAULT_DELAY, sleeper: Kernel)
      sites.map.with_index do |site, index|
        sleeper.sleep(delay) if index.positive?
        check(site)
      end
    end

    private

    def with_retries(site)
      attempts = 0

      loop do
        attempts += 1
        response = yield
        if retryable_response?(response, attempts)
          @sleeper.sleep(retry_delay(response, attempts))
          next
        end

        break result(site, response, attempts)
      rescue StandardError => e
        if retryable_error?(e, attempts)
          @sleeper.sleep(2**(attempts - 1))
          next
        end

        break site.merge("success" => false, "status" => nil, "error" => e.message, "attempts" => attempts)
      end
    end

    def retryable_response?(response, attempts)
      RETRYABLE_STATUSES.include?(response.code.to_i) && attempts <= MAX_RETRIES
    end

    def retryable_error?(error, attempts)
      transient_error?(error) && attempts <= MAX_RETRIES
    end

    def retry_delay(response, attempts)
      retry_after = response["Retry-After"]
      retry_after&.match?(/\A\d+\z/) ? retry_after.to_i : 2**(attempts - 1)
    end

    def transient_error?(error)
      error.is_a?(Timeout::Error) || error.is_a?(SocketError) || error.is_a?(EOFError) || error.is_a?(IOError)
    end

    def result(site, response, attempts)
      site.merge(
        "success" => response.is_a?(Net::HTTPSuccess),
        "status" => response.code.to_i,
        "error" => nil,
        "attempts" => attempts
      )
    end

    def request(uri, redirects_remaining = MAX_REDIRECTS)
      request = Net::HTTP::Get.new(uri)
      request["User-Agent"] = USER_AGENT

      response = Net::HTTP.start(
        uri.host,
        uri.port,
        use_ssl: uri.scheme == "https",
        open_timeout: @timeout,
        read_timeout: @timeout
      ) { |http| http.request(request) }

      follow_redirect(uri, response, redirects_remaining)
    end

    def follow_redirect(uri, response, redirects_remaining)
      return response unless response.is_a?(Net::HTTPRedirection)
      raise "Too many redirects" unless redirects_remaining.positive?

      location = response["location"]
      raise "Redirect response has no location" unless location

      request(URI.join(uri, location), redirects_remaining - 1)
    end
  end
end
