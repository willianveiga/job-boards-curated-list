# frozen_string_literal: true

require "hiring_catalog/registry"

RSpec.describe HiringCatalog::Registry do
  describe ".fetch" do
    it "returns the allowlisted catalog path" do
      expect(described_class.fetch("ashby")).to eq(File.expand_path("../../data/ashby.json", __dir__))
    end

    it "rejects unsupported job boards" do
      expect { described_class.fetch("lever") }.to raise_error(
        HiringCatalog::UnsupportedJobBoardError,
        "Unsupported job board: lever"
      )
    end
  end
end
