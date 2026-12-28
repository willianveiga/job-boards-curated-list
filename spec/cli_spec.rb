# frozen_string_literal: true

require "fileutils"
require "json"
require "open3"
require "rbconfig"
require "tmpdir"

RSpec.describe "command-line interface" do
  let(:catalog_data) do
    {
      "job_board" => {
        "name" => "ashby",
        "base_url" => "https://jobs.ashbyhq.com",
        "url_template" => "{base_url}/{company}",
        "companies" => %w[constructor curri]
      }
    }
  end

  around do |example|
    Dir.mktmpdir do |directory|
      @project_directory = directory
      FileUtils.cp_r("bin", directory)
      FileUtils.cp_r("lib", directory)
      FileUtils.mkdir_p(File.join(directory, "data"))
      File.write(catalog_path, JSON.pretty_generate(catalog_data))
      example.run
    end
  end

  it "prints the version from both commands" do
    maintain_output, maintain_status = run_command("maintain_companies", "--version")
    check_output, check_status = run_command("check_sites", "--version")

    expect(maintain_status).to be_success
    expect(check_status).to be_success
    expect(maintain_output).to eq("0.0.1\n")
    expect(check_output).to eq("0.0.1\n")
  end

  it "adds companies to the selected catalog" do
    _output, status = run_command("maintain_companies", "ashby", "add", " Zebra ", "acme")

    expect(status).to be_success
    expect(companies).to eq(%w[acme constructor curri zebra])
  end

  it "removes multiple companies from the selected catalog" do
    _output, status = run_command("maintain_companies", "ashby", "remove", "CONSTRUCTOR", " curri ")

    expect(status).to be_success
    expect(companies).to be_empty
  end

  it "lists without modifying the selected catalog" do
    original = File.read(catalog_path)
    output, status = run_command("maintain_companies", "ashby", "list")

    expect(status).to be_success
    expect(JSON.parse(output)).to eq(catalog_data)
    expect(File.read(catalog_path)).to eq(original)
  end

  it "rejects unsupported boards in both commands" do
    _maintain_output, maintain_status = run_command("maintain_companies", "lever", "list")
    _check_output, check_status = run_command("check_sites", "lever")

    expect(maintain_status).not_to be_success
    expect(check_status).not_to be_success
  end

  def catalog_path
    File.join(@project_directory, "data", "ashby.json")
  end

  def companies
    JSON.parse(File.read(catalog_path)).dig("job_board", "companies")
  end

  def run_command(command, *arguments)
    script = File.join(@project_directory, "bin", command)
    output, error, status = Open3.capture3(RbConfig.ruby, script, *arguments)
    [ output + error, status ]
  end
end
