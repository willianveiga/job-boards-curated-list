# frozen_string_literal: true

RSpec.describe HiringCatalog::UrlChecker do
  subject(:result) { checker.check(site) }

  let(:checker) { described_class.new(timeout: 2, sleeper: sleeper) }
  let(:site) { { 'name' => 'Example', 'url' => 'https://example.com/jobs' } }
  let(:http) { instance_double(Net::HTTP) }
  let(:sleeper) { class_double(Kernel, sleep: nil) }

  before do
    allow(Net::HTTP).to receive(:start).and_yield(http)
  end

  it 'records a successful response' do
    allow(http).to receive(:request).and_return(Net::HTTPOK.new('1.1', '200', 'OK'))

    expect(result).to include('success' => true, 'status' => 200, 'error' => nil, 'attempts' => 1)
  end

  it 'records a non-successful response' do
    allow(http).to receive(:request).and_return(Net::HTTPNotFound.new('1.1', '404', 'Not Found'))

    expect(result).to include('success' => false, 'status' => 404, 'error' => nil, 'attempts' => 3)
    expect(sleeper).to have_received(:sleep).twice
  end

  it 'records network errors instead of raising' do
    allow(http).to receive(:request).and_raise(Net::OpenTimeout, 'execution expired')

    expect(result).to include('success' => false, 'status' => nil, 'error' => 'execution expired', 'attempts' => 3)
  end

  it 'keeps a site when a retry succeeds' do
    not_found = Net::HTTPNotFound.new('1.1', '404', 'Not Found')
    success = Net::HTTPOK.new('1.1', '200', 'OK')
    allow(http).to receive(:request).and_return(not_found, success)

    expect(result).to include('success' => true, 'status' => 200, 'attempts' => 2)
  end

  it 'honors Retry-After for rate limits' do
    rate_limited = Net::HTTPTooManyRequests.new('1.1', '429', 'Too Many Requests')
    rate_limited['Retry-After'] = '7'
    allow(http).to receive(:request).and_return(rate_limited, Net::HTTPOK.new('1.1', '200', 'OK'))

    result

    expect(sleeper).to have_received(:sleep).with(7)
  end

  it 'follows redirects' do
    redirect = Net::HTTPFound.new('1.1', '302', 'Found')
    redirect['location'] = '/new-jobs'
    allow(http).to receive(:request).and_return(redirect, Net::HTTPOK.new('1.1', '200', 'OK'))

    expect(result).to include('success' => true, 'status' => 200, 'attempts' => 1)
  end

  it 'rejects redirects without a location' do
    allow(http).to receive(:request).and_return(Net::HTTPFound.new('1.1', '302', 'Found'))

    expect(result).to include(
      'success' => false,
      'status' => nil,
      'error' => 'Redirect response has no location',
      'attempts' => 1
    )
  end

  it 'stops following redirects at the limit' do
    redirect = Net::HTTPFound.new('1.1', '302', 'Found')
    redirect['location'] = '/again'
    allow(http).to receive(:request).and_return(redirect)

    expect(result).to include(
      'success' => false,
      'status' => nil,
      'error' => 'Too many redirects',
      'attempts' => 1
    )
  end

  describe '#check_all' do
    before do
      allow(http).to receive(:request).and_return(Net::HTTPOK.new('1.1', '200', 'OK'))
    end

    it 'checks sequentially and pauses only between requests' do
      checker.check_all([ site, site, site ], delay: 1.5, sleeper: sleeper)

      expect(sleeper).to have_received(:sleep).with(1.5).twice
    end
  end
end
