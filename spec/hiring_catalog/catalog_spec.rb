# frozen_string_literal: true

require 'hiring_catalog/catalog'

RSpec.describe HiringCatalog::Catalog do
  subject(:catalog) { described_class.new(data) }

  let(:data) do
    {
      'job_board' => {
        'name' => 'ashby',
        'base_url' => 'https://jobs.ashbyhq.com/',
        'url_template' => '{base_url}/{company}',
        'companies' => %w[constructor curri]
      }
    }
  end

  describe '#sites' do
    let(:expected_sites) do
      [
        { 'name' => 'constructor', 'url' => 'https://jobs.ashbyhq.com/constructor' },
        { 'name' => 'curri', 'url' => 'https://jobs.ashbyhq.com/curri' }
      ]
    end

    it 'expands company slugs into checkable URLs' do
      expect(catalog.sites).to eq(expected_sites)
    end

    it 'uses the job board URL template' do
      data.fetch('job_board')['url_template'] = '{base_url}/company/{company}/jobs'

      expect(catalog.sites.first.fetch('url')).to eq('https://jobs.ashbyhq.com/company/constructor/jobs')
    end

    it 'ignores duplicate company handles' do
      data.fetch('job_board')['companies'] = [ 'Constructor', 'constructor', ' CONSTRUCTOR ' ]

      expect(catalog.sites).to eq([ { 'name' => 'constructor', 'url' => 'https://jobs.ashbyhq.com/constructor' } ])
    end
  end

  describe '#add' do
    it 'normalizes, sorts, and deduplicates company slugs' do
      catalog.add([ ' Constructor ', 'Acme' ])

      expect(catalog.companies).to eq(%w[acme constructor curri])
    end

    it 'trims spaces, tabs, and line breaks' do
      catalog.add([ "\n\t Acme \r\n" ])

      expect(catalog.companies).to eq(%w[acme constructor curri])
    end

    it 'rejects blank handles' do
      expect { catalog.add([ " \n\t " ]) }.to raise_error(
        HiringCatalog::InvalidCompanyError,
        'Company handle cannot be blank'
      )
    end
  end

  describe '#remove' do
    it 'removes matching company slugs' do
      catalog.remove([ 'CURRI' ])

      expect(catalog.companies).to eq([ 'constructor' ])
    end

    it 'trims spaces, tabs, and line breaks' do
      catalog.remove([ "\n\t CURRI \r\n" ])

      expect(catalog.companies).to eq([ 'constructor' ])
    end

    it 'does not remove similarly named companies' do
      data.fetch('job_board')['companies'] = %w[acme acme-labs labs-acme]

      expect { catalog.remove([ 'acme' ]) }.to change(catalog, :companies).to(%w[acme-labs labs-acme])
    end

    it 'rejects unknown handles without removing valid ones' do
      original_companies = catalog.companies

      expect { catalog.remove(%w[curri missing]) }.to raise_error(
        HiringCatalog::UnknownCompaniesError,
        'Unknown company handle(s): missing'
      )
      expect(catalog.companies).to eq(original_companies)
    end
  end

  describe '#to_h' do
    it 'emits the canonical job-board JSON structure' do
      expect(catalog.to_h).to eq(data)
    end

    it 'preserves URL construction metadata' do
      catalog.add([ 'acme' ])

      expect(catalog.to_h.fetch('job_board')).to include(
        'base_url' => 'https://jobs.ashbyhq.com/',
        'url_template' => '{base_url}/{company}'
      )
    end

    it 'always normalizes, deduplicates, and orders companies alphabetically' do
      data.fetch('job_board')['companies'] = [ 'Zebra', ' acme ', 'MIDDLE', 'ACME' ]

      expect(catalog.to_h.dig('job_board', 'companies')).to eq(%w[acme middle zebra])
    end
  end
end
