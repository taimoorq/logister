# frozen_string_literal: true

require "rails_helper"
require "json"
require "open3"
require "rbconfig"
require "tmpdir"
require "yaml"

RSpec.describe Logister::ReleaseImpact do
  subject(:validate) do
    described_class.new(
      ecosystem_path: Rails.root.join("config/ecosystem.yml"),
      impact_paths: impact_paths,
      changed_files: changed_files
    ).validate!
  end

  let(:changed_files) { [ "app/services/ingest_event_payload_normalizer.rb" ] }
  let(:impact_paths) { [ impact_path ] }
  let(:impact) do
    {
      "schema_version" => 1,
      "id" => "telemetry-evidence-contract",
      "release_version" => Rails.root.join("VERSION").read.strip,
      "summary" => "Add a compatible telemetry evidence envelope.",
      "backend" => {
        "bump" => "minor",
        "compatibility" => "expand",
        "activation" => "backend_first_dark"
      },
      "contracts" => [ "telemetry_ingest" ],
      "contract_sha256" => {
        "telemetry_ingest" => contract_digest("telemetry_ingest")
      },
      "consumers" => telemetry_consumer_decisions
    }
  end
  let(:telemetry_consumer_decisions) do
    %w[
      logister-ruby logister-js logister-python logister-dotnet logister-android logister-ios
    ].to_h do |consumer|
      [ consumer, { "bump" => "none", "reason" => "The existing payload remains compatible for this consumer." } ]
    end
  end

  around do |example|
    Dir.mktmpdir("release-impact-spec") do |directory|
      @impact_path = Pathname(directory).join("impact.yml")
      example.run
    end
  end

  def impact_path
    @impact_path.tap { |path| path.write(YAML.dump(impact)) }
  end

  def contract_digest(contract)
    ecosystem = YAML.safe_load_file(Rails.root.join("config/ecosystem.yml"), aliases: false)
    described_class.contract_digest(
      repo_root: Rails.root,
      paths: ecosystem.dig("contracts", contract, "source_files")
    )
  end

  it "accepts an explicit decision for every consumer of a changed contract" do
    result = validate

    expect(result.triggered_contracts).to eq([ "telemetry_ingest" ])
    expect(result.consumer_decisions.keys).to contain_exactly(
      "logister-ruby", "logister-js", "logister-python", "logister-dotnet", "logister-android", "logister-ios"
    )
  end

  it "requires a release-impact record for a release-sensitive change" do
    expect do
      described_class.new(
        ecosystem_path: Rails.root.join("config/ecosystem.yml"),
        impact_paths: [],
        changed_files: changed_files
      ).validate!
    end.to raise_error(described_class::ValidationError, /no changed config\/release-impact/)
  end

  it "requires every contract consumer to have an explicit decision" do
    telemetry_consumer_decisions.delete("logister-ios")

    expect { validate }.to raise_error(described_class::ValidationError, /requires explicit decisions for: logister-ios/)
  end

  it "rejects unsupported bump classes and short reasons" do
    telemetry_consumer_decisions["logister-ios"] = { "bump" => "feature", "reason" => "no" }

    expect { validate }.to raise_error(described_class::ValidationError) do |error|
      expect(error.errors).to include(
        a_string_matching(/logister-ios bump is invalid/),
        a_string_matching(/logister-ios reason must be 12\.\.500/)
      )
    end
  end

  it "rejects secrets and local user paths from public release metadata" do
    local_path = File.join("/", "Users", "example", "private-notes")
    fake_credential = "github_#{"pat"}_#{"a" * 26}"
    impact["summary"] = "Read #{local_path} and use ?token=#{fake_credential}."

    expect { validate }.to raise_error(described_class::ValidationError) do |error|
      expect(error.errors).to include(
        a_string_matching(/GitHub credential/),
        a_string_matching(/credential-bearing URL/),
        a_string_matching(/local user path/)
      )
    end
  end

  it "rejects consumers absent from the ecosystem registry" do
    impact["consumers"]["private-addon"] = {
      "bump" => "patch",
      "reason" => "This repository is not part of the public ecosystem."
    }

    expect { validate }.to raise_error(described_class::ValidationError, /unknown consumers: private-addon/)
  end

  it "rejects duplicate release-impact identifiers" do
    duplicate_path = impact_path.dirname.join("duplicate.yml")
    duplicate_path.write(YAML.dump(impact))
    impact_paths << duplicate_path

    expect { validate }.to raise_error(described_class::ValidationError, /id "telemetry-evidence-contract" is duplicated/)
  end

  it "rejects a stale contract digest" do
    impact["contract_sha256"]["telemetry_ingest"] = "0" * 64

    expect { validate }.to raise_error(described_class::ValidationError, /contract_sha256.telemetry_ingest is stale/)
  end

  it "validates the ecosystem manifest without requiring an impact record when no sensitive path changed" do
    result = described_class.new(
      ecosystem_path: Rails.root.join("config/ecosystem.yml"),
      impact_paths: [],
      changed_files: [ "app/views/home/index.html.erb" ]
    ).validate!

    expect(result.triggered_contracts).to be_empty
  end

  it "allows historical records to retain different consumer decisions in all-record validation" do
    historical_path = impact_path.dirname.join("historical.yml")
    historical = impact.deep_dup
    historical["id"] = "historical-telemetry-contract"
    historical["release_version"] = "3.6"
    historical["contract_sha256"]["telemetry_ingest"] = "0" * 64
    historical["consumers"]["logister-ios"] = {
      "bump" => "minor",
      "reason" => "The historical release added a compatible iOS evidence capability."
    }
    historical_path.write(YAML.dump(historical))

    result = described_class.new(
      ecosystem_path: Rails.root.join("config/ecosystem.yml"),
      impact_paths: [ impact_path, historical_path ],
      changed_files: []
    ).validate!

    expect(result.triggered_contracts).to be_empty
  end

  it "does not let a historical record satisfy a current release-sensitive change" do
    impact["release_version"] = "3.6"

    expect { validate }.to raise_error(
      described_class::ValidationError,
      /no changed config\/release-impact\/\*\.yml record for VERSION/
    )
  end

  it "still rejects conflicting consumer decisions within one active change" do
    second_path = impact_path.dirname.join("second.yml")
    second = impact.deep_dup
    second["id"] = "second-telemetry-contract"
    second["consumers"]["logister-ios"] = {
      "bump" => "minor",
      "reason" => "This active change requests an incompatible second iOS decision."
    }
    second_path.write(YAML.dump(second))

    expect do
      described_class.new(
        ecosystem_path: Rails.root.join("config/ecosystem.yml"),
        impact_paths: [ impact_path, second_path ],
        changed_files: changed_files
      ).validate!
    end.to raise_error(described_class::ValidationError, /conflicting bumps none and minor/)
  end

  it "rejects revision arguments that could be interpreted as Git options or shell input" do
    expect(Open3).not_to receive(:capture3)

    expect do
      described_class.changed_files(repo_root: Rails.root, base: "--output=/tmp/changed", head: "HEAD; touch /tmp/pwned")
    end.to raise_error(described_class::ValidationError, /Git references must use/)
  end

  describe ".catalog_publication_differences" do
    attr_reader :repo, :base

    around do |example|
      Dir.mktmpdir("catalog-publication-spec") do |directory|
        @repo = Pathname(directory)
        example.run
      end
    end

    before do
      git("init", "--quiet")
      write("VERSION", "4.2.0\n")
      write("README.md", "# Fixture\n")
      write("config/ecosystem-versions.json", catalog(backend: "4.1.0", cli: "1.3.0"))
      write("config/release-impact/current-release.yml", "id: current-release\n")
      write("bin/sync-doc-versions", Rails.root.join("bin/sync-doc-versions").read)
      write("public/llms.txt", "Run ghcr.io/taimoorq/logister:v4.1.0 to self-host.\n")
      write("cloudflare-docs/cli/index.html", "<p>The current public CLI version is <code>1.3.0</code>.</p>\n")
      write("app/models/project_integration_definition.rb", "# Integration definitions.\n")
      @base = commit("Base")
    end

    def git(*arguments)
      identity = %w[-c user.name=Spec -c user.email=spec@example.invalid -c commit.gpgsign=false]
      output, error, status = Open3.capture3("git", "-C", repo.to_s, *identity, *arguments)
      raise "git #{arguments.first} failed: #{error}" unless status.success?

      output.strip
    end

    def write(path, content)
      repo.join(path).tap { |file| file.dirname.mkpath }.write(content)
    end

    def commit(message)
      git("add", "--all")
      git("commit", "--quiet", "--message", message)
      git("rev-parse", "HEAD")
    end

    def catalog(backend:, cli:)
      JSON.pretty_generate(
        "schema_version" => 1,
        "backend" => { "version" => backend },
        "addons" => { "logister-cli" => { "version" => cli } }
      ) + "\n"
    end

    # What the reconcile job does: replace the catalog, then let the sync script rewrite the references.
    def publish_catalog
      write("config/ecosystem-versions.json", catalog(backend: "4.2.0", cli: "1.4.0"))
      system(RbConfig.ruby, "bin/sync-doc-versions", chdir: repo.to_s, out: File::NULL, err: File::NULL, exception: true)
    end

    def differences(head, from: base)
      described_class.catalog_publication_differences(repo_root: repo, base: from, head: head)
    end

    it "finds no difference when only the catalog and the references derived from it changed" do
      publish_catalog
      head = commit("Publish catalog")

      expect(git("diff", "--name-only", base, head).lines(chomp: true)).to contain_exactly(
        "cloudflare-docs/cli/index.html", "config/ecosystem-versions.json", "public/llms.txt"
      )
      expect(differences(head)).to eq([])
    end

    it "does not apply when the catalog is unchanged" do
      write("public/llms.txt", "Run ghcr.io/taimoorq/logister:v4.2.0 to self-host.\n")

      expect(differences(commit("Edit a reference by hand"))).to be_nil
    end

    it "does not apply when the catalog is removed" do
      repo.join("config/ecosystem-versions.json").delete

      expect(differences(commit("Remove catalog"))).to be_nil
    end

    it "reports a derived file that was also edited by hand" do
      publish_catalog
      repo.join("public/llms.txt").write("Logister now supports another integration.\n", mode: "a")

      expect(differences(commit("Publish catalog and edit the guide"))).to eq([ "public/llms.txt" ])
    end

    it "reports a reference the change left stale" do
      write("config/ecosystem-versions.json", catalog(backend: "4.2.0", cli: "1.4.0"))

      expect(differences(commit("Change the catalog only"))).to contain_exactly(
        "cloudflare-docs/cli/index.html", "public/llms.txt"
      )
    end

    it "reports changed, added, and removed files outside the publication" do
      publish_catalog
      write("app/models/project_integration_definition.rb", "# Changed integration definitions.\n")
      write("app/models/project_experience_definition.rb", "# New experience definitions.\n")
      repo.join("README.md").delete

      expect(differences(commit("Publish catalog with other changes"))).to contain_exactly(
        "README.md", "app/models/project_experience_definition.rb", "app/models/project_integration_definition.rb"
      )
    end

    it "rebuilds with the base's sync script, so a changed script is reported" do
      publish_catalog
      repo.join("bin/sync-doc-versions").write("\n# Changed rewrite rules.\n", mode: "a")

      expect(differences(commit("Publish catalog with a changed script"))).to eq([ "bin/sync-doc-versions" ])
    end

    it "reports the sync script when it cannot read the changed catalog" do
      write("config/ecosystem-versions.json", "{}\n")

      expect(differences(commit("Break the catalog"))).to contain_exactly(
        a_string_starting_with("bin/sync-doc-versions (failed: ")
      )
    end

    it "leaves release-impact records to their own validation" do
      publish_catalog
      write("config/release-impact/current-release.yml", "id: current-release\nsummary: Refreshed.\n")

      expect(differences(commit("Publish catalog and refresh a record"))).to eq([])
    end

    it "accepts the merge commit CI checks out after the base branch moved" do
      git("checkout", "--quiet", "-b", "catalog")
      publish_catalog
      commit("Publish catalog")
      git("checkout", "--quiet", "-")
      write("app/models/project_integration_definition.rb", "# Changed on the base branch.\n")
      moved_base = commit("Unrelated change on the base branch")
      git("merge", "--quiet", "--no-ff", "--no-edit", "catalog")

      expect(differences(git("rev-parse", "HEAD"), from: moved_base)).to eq([])
    end
  end
end
