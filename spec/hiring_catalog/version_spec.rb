# frozen_string_literal: true

require "hiring_catalog/version"

RSpec.describe HiringCatalog::VERSION do
  it "uses semantic versioning" do
    expect(HiringCatalog::VERSION).to match(/\A\d+\.\d+\.\d+\z/)
  end
end
