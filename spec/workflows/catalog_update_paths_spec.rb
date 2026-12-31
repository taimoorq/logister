# frozen_string_literal: true

require "spec_helper"
require "fileutils"
require "json"
require "open3"
require "pathname"
require "tmpdir"
require "yaml"
require_relative "../../lib/logister/release_impact"

RSpec.describe "Catalog update path validation" do
  let(:workflow) do
    YAML.safe_load_file(Pathname.new(__dir__).join("../../.github/workflows/release-set-reconcile.yml"), aliases: true)
  end
  let(:steps) { workflow.fetch("jobs").fetch("reconcile").fetch("steps") }
  let(:validation_script) { steps.find { |step| step["name"] == "Validate catalog update paths" }.fetch("run") }

  # Paths are changed from "before" to "after"; records are release-impact records, by id,
  # whose content changes in the same way as a refreshed hash.
  def validate_changes(paths, records: {})
    Dir.mktmpdir("catalog-update-paths-") do |directory|
      system("git", "init", "--quiet", directory, exception: true)
      FileUtils.mkdir_p(File.join(directory, "config/release-sets"))
      File.write(File.join(directory, "config/release-sets/v4.1.0.yml"), YAML.dump("impact_records" => [ "current-release" ]))
      File.write(File.join(directory, "VERSION"), "4.1.0\n")
      FileUtils.mkdir_p(File.join(directory, "config/release-impact"))
      write_records = lambda do |hash|
        records.each do |id, record|
          content = record.merge("contract_sha256" => record.fetch("contracts").to_h { |contract| [ contract, hash ] })
          File.write(File.join(directory, "config/release-impact/#{id}.yml"), YAML.dump(content))
        end
      end
      write_records.call("before")
      paths.each do |path|
        file = File.join(directory, path)
        FileUtils.mkdir_p(File.dirname(file))
        File.write(file, "before\n")
      end
      system("git", "-C", directory, "add", ".", exception: true)
      paths.each { |path| File.write(File.join(directory, path), "after\n") }
      write_records.call("after")

      Open3.capture3({ "RELEASE_SET_PATH" => "config/release-sets/v4.1.0.yml" }, "bash", "-c", validation_script, chdir: directory)
    end
  end

  it "accepts the Markdown mobile guide and the other generated catalog surfaces" do
    paths = %w[
      config/ecosystem-versions.json README.md public/llms.txt public/llms-full.txt
      docs/mobile-add-ons.md docs/openapi.yaml app/services/logister/cli_capabilities.rb
      spec/requests/api/v1/cli_capabilities_spec.rb app/views/home/index.html.erb
      cloudflare-docs/docs/mobile/index.html cloudflare-docs/llms-full.txt
      config/release-impact/current-release.yml
    ]
    stdout, stderr, status = validate_changes(paths)

    expect(status).to be_success, "#{stdout}\n#{stderr}"
  end

  %w[docs/mobile-add-ons.yaml app/controllers/projects_controller.rb .github/workflows/release.yml config/release-impact/unrelated-release.yml].each do |path|
    it "rejects unrelated changes to #{path} even alongside the mobile guide" do
      _stdout, stderr, status = validate_changes([ "docs/mobile-add-ons.md", path ])

      expect(status).not_to be_success
      expect(stderr).to include("Catalog sync attempted to modify unsupported files:", path)
    end
  end

  it "accepts a refreshed discovery record that was added at this version after the release" do
    records = { "merged-after-release" => { "release_version" => "4.1.0", "contracts" => [ "integration_discovery" ] } }
    stdout, stderr, status = validate_changes([ "docs/mobile-add-ons.md" ], records: records)

    expect(status).to be_success, "#{stdout}\n#{stderr}"
  end

  {
    "of an earlier version" => { "release_version" => "4.0.0", "contracts" => [ "integration_discovery" ] },
    "of another contract" => { "release_version" => "4.1.0", "contracts" => [ "cli_api" ] }
  }.each do |kind, record|
    it "rejects a changed record #{kind}" do
      _stdout, stderr, status = validate_changes([ "docs/mobile-add-ons.md" ], records: { "other-record" => record })

      expect(status).not_to be_success
      expect(stderr).to include("Catalog sync attempted to modify unsupported files:", "config/release-impact/other-record.yml")
    end
  end

  it "lets the catalog bot supply Git credentials instead of persisting the checkout token" do
    checkout = steps.find { |step| step["name"] == "Check out public release metadata" }

    expect(checkout.fetch("with").fetch("persist-credentials")).to be(false)
  end

  it "refreshes discovery evidence while preserving the reviewed release decisions" do
    root = Pathname.new(__dir__).join("../..").expand_path
    refresh_script = steps.find { |step| step["name"] == "Refresh catalog release-impact evidence" }.fetch("run")
    version = root.join("VERSION").read.strip
    release_set_path = "config/release-sets/v#{version}.yml"
    release_set = YAML.safe_load_file(root.join(release_set_path))
    impact_paths = release_set.fetch("impact_records").map { |id| "config/release-impact/#{id}.yml" }
    sources = YAML.safe_load_file(root.join("config/ecosystem.yml")).fetch("contracts").values.flat_map { |contract| contract.fetch("source_files") }
    fixture_paths = [ "VERSION", release_set_path, "lib/logister/release_impact.rb", "bin/check-release-impact", *sources, *impact_paths ].uniq

    Dir.mktmpdir("catalog-impact-") do |directory|
      fixture_paths.each do |path|
        FileUtils.mkdir_p(File.dirname(File.join(directory, path)))
        FileUtils.cp(root.join(path), File.join(directory, path), preserve: true)
      end
      original_records = impact_paths.to_h { |path| [ path, YAML.safe_load_file(File.join(directory, path)) ] }
      mobile_guide = File.join(directory, "docs/mobile-add-ons.md")
      File.write(mobile_guide, File.read(mobile_guide).gsub(/(?<=logister-android:)\d+\.\d+\.\d+/) do |version_text|
        parts = version_text.split(".")
        parts[-1] = parts[-1].to_i.succ.to_s
        parts.join(".")
      end)
      env = { "RELEASE_SET_PATH" => release_set_path }
      stdout, stderr, status = Open3.capture3(env, "bash", "-c", refresh_script, chdir: directory)

      expect(status).to be_success, "#{stdout}\n#{stderr}"
      original_records.each do |path, original|
        updated = YAML.safe_load_file(File.join(directory, path))
        expect(updated.except("contract_sha256")).to eq(original.except("contract_sha256"))
        expect(updated.fetch("contract_sha256").except("integration_discovery")).to eq(original.fetch("contract_sha256").except("integration_discovery"))
        if original.fetch("contracts").include?("integration_discovery")
          expect(updated.dig("contract_sha256", "integration_discovery")).not_to eq(original.dig("contract_sha256", "integration_discovery"))
        else
          expect(updated).to eq(original)
        end
      end

      first_run = impact_paths.to_h { |path| [ path, File.read(File.join(directory, path)) ] }
      _stdout, stderr, status = Open3.capture3(env, "bash", "-c", refresh_script, chdir: directory)
      expect(status).to be_success, stderr
      expect(impact_paths.to_h { |path| [ path, File.read(File.join(directory, path)) ] }).to eq(first_run)
    end
  end

  # The catalog pull request rewrites version references in files that belong to the
  # integration_discovery contract. These examples build that pull request from the real tree
  # the way the reconcile job does and run the release impact step of CI against it.
  describe "the release impact check on the catalog pull request" do
    let(:root) { Pathname.new(__dir__).join("../..").expand_path }
    let(:ecosystem) { YAML.safe_load_file(root.join("config/ecosystem.yml")) }
    let(:discovery) { ecosystem.fetch("contracts").fetch("integration_discovery") }
    let(:release_set_path) { "config/release-sets/v#{root.join("VERSION").read.strip}.yml" }
    let(:refresh_script) { steps.find { |step| step["name"] == "Refresh catalog release-impact evidence" }.fetch("run") }
    let(:impact_step) do
      ci = YAML.safe_load_file(root.join(".github/workflows/ci.yml"), aliases: true)
      impact_steps = ci.fetch("jobs").fetch("release_impact").fetch("steps")
      impact_steps.find { |step| step["name"] == "Validate ecosystem release impact" }.fetch("run")
    end
    let(:fixture_paths) do
      sources = ecosystem.fetch("contracts").values.flat_map { |contract| contract.fetch("source_files") }
      globs = %w[
        VERSION README.md bin/check-release-impact bin/sync-doc-versions lib/logister/release_impact.rb
        config/ecosystem.yml config/ecosystem-versions.json config/release-impact/*.yml config/release-sets/*.yml
        public/llms*.txt cloudflare-docs/**/*.html cloudflare-docs/llms*.txt app/views/**/*.erb
        app/services/logister/cli_capabilities.rb spec/requests/api/v1/cli_capabilities_spec.rb
      ]
      (sources + globs.flat_map { |glob| Dir.glob(glob, base: root.to_s) }).uniq
    end

    around do |example|
      Dir.mktmpdir("catalog-pull-request-") do |directory|
        @directory = directory
        fixture_paths.each do |path|
          FileUtils.mkdir_p(File.dirname(File.join(directory, path)))
          FileUtils.cp(root.join(path), File.join(directory, path), preserve: true)
        end
        example.run
      end
    end

    def run!(*command, env: {})
      stdout, stderr, status = Open3.capture3(env, *command, chdir: @directory)
      raise "#{command.first(3).join(" ")} failed:\n#{stdout}\n#{stderr}" unless status.success?

      stdout.strip
    end

    def commit(message)
      identity = %w[-c user.name=Spec -c user.email=spec@example.invalid -c commit.gpgsign=false]
      run!("git", "add", "--all")
      run!("git", *identity, "commit", "--quiet", "--message", message)
      run!("git", "rev-parse", "HEAD")
    end

    def next_patch(version)
      parts = version.split(".")
      [ *parts[0..1], parts.fetch(2, "0").to_i.succ ].join(".")
    end

    # Stands in for the reconcile job: a newer backend and newer add-ons in the catalog, the
    # references rewritten from it, then the workflow's own evidence refresh and path validation.
    def publish_catalog(addons:, refresh_evidence: true)
      path = File.join(@directory, "config/ecosystem-versions.json")
      catalog = JSON.parse(File.read(path))
      catalog.fetch("backend")["version"] = next_patch(catalog.dig("backend", "version"))
      addons.each { |id| catalog.fetch("addons").fetch(id)["version"] = next_patch(catalog.dig("addons", id, "version")) }
      File.write(path, "#{JSON.pretty_generate(catalog)}\n")
      run!("ruby", "bin/sync-doc-versions")
      return unless refresh_evidence

      env = { "RELEASE_SET_PATH" => release_set_path }
      run!("bash", "-c", refresh_script, env: env)
      run!("bash", "-c", validation_script, env: env)
    end

    def release_impact(event, base:, head:)
      env = { "EVENT_NAME" => event, "BASE_SHA" => base, "BEFORE_SHA" => base, "HEAD_SHA" => head }
      Open3.capture3(env, "bash", "-c", impact_step, chdir: @directory)
    end

    def changed_paths(base, head)
      run!("git", "diff", "--name-only", base, head).lines(chomp: true)
    end

    def owned_by_discovery?(path)
      discovery.fetch("owned_paths").any? { |pattern| File.fnmatch?(pattern, path, Logister::ReleaseImpact::FILE_MATCH_FLAGS) }
    end

    it "needs no impact record when only package references change" do
      run!("git", "init", "--quiet")
      base = commit("Base")
      publish_catalog(addons: %w[logister-cli])
      head = commit("Publish verified ecosystem catalog")

      changed = changed_paths(base, head)
      expect(changed).to include("config/ecosystem-versions.json", "public/llms.txt")
      expect(changed.grep(%r{\Aconfig/release-impact/})).to be_empty

      %w[pull_request push].each do |event|
        stdout, stderr, status = release_impact(event, base: base, head: head)

        expect(status).to be_success, "#{event}: #{stdout}\n#{stderr}"
        expect(stdout).to include("Catalog publication:", "Release impact verified: contracts=none")
      end
    end

    it "accepts a mobile version change, which rewrites a source of the discovery contract" do
      run!("git", "init", "--quiet")
      base = commit("Base")
      publish_catalog(addons: %w[logister-android logister-ios])
      head = commit("Publish verified ecosystem catalog")

      expect(changed_paths(base, head)).to include(*discovery.fetch("source_files").grep(/mobile/))
      stdout, stderr, status = release_impact("pull_request", base: base, head: head)

      expect(status).to be_success, "#{stdout}\n#{stderr}"
      expect(stdout).to include("Catalog publication:")
    end

    # A decision recorded at the current version by a change that is not released yet.
    def add_discovery_record
      consumers = discovery.fetch("consumers").to_h do |id|
        [ id, { "bump" => "none", "reason" => "Fixture decision for the catalog publication examples." } ]
      end
      digest = Logister::ReleaseImpact.contract_digest(repo_root: @directory, paths: discovery.fetch("source_files"))
      File.write(File.join(@directory, "config/release-impact/fixture-discovery-record.yml"), YAML.dump(
        "schema_version" => 1,
        "id" => "fixture-discovery-record",
        "release_version" => root.join("VERSION").read.strip,
        "summary" => "Fixture record that pins the discovery contract hash.",
        "backend" => { "bump" => "none", "compatibility" => "compatible", "activation" => "immediate" },
        "contracts" => [ "integration_discovery" ],
        "contract_sha256" => { "integration_discovery" => digest },
        "consumers" => consumers
      ))
    end

    it "keeps a record added since the release current when a mobile version changes" do
      add_discovery_record
      run!("git", "init", "--quiet")
      base = commit("Base")
      publish_catalog(addons: %w[logister-android])
      head = commit("Publish verified ecosystem catalog")

      expect(changed_paths(base, head)).to include("config/release-impact/fixture-discovery-record.yml")
      stdout, stderr, status = release_impact("pull_request", base: base, head: head)

      expect(status).to be_success, "#{stdout}\n#{stderr}"
      expect(stdout).to include("Catalog publication:")
    end

    it "checks every record, so a publication cannot leave a current contract hash stale" do
      add_discovery_record
      run!("git", "init", "--quiet")
      base = commit("Base")
      publish_catalog(addons: %w[logister-android], refresh_evidence: false)
      head = commit("Publish verified ecosystem catalog without refreshing evidence")

      _stdout, stderr, status = release_impact("pull_request", base: base, head: head)

      expect(status).not_to be_success
      expect(stderr).to include("fixture-discovery-record.yml contract_sha256.integration_discovery is stale")
    end

    it "still requires a decision when the pull request also edits a discovery surface by hand" do
      run!("git", "init", "--quiet")
      base = commit("Base")
      publish_catalog(addons: %w[logister-cli])
      File.write(File.join(@directory, "public/llms.txt"), "Logister now supports another integration.\n", mode: "a")
      head = commit("Publish verified ecosystem catalog and edit the guide")

      expect(changed_paths(base, head).select { |path| owned_by_discovery?(path) }).to include("public/llms.txt")
      _stdout, stderr, status = release_impact("pull_request", base: base, head: head)

      expect(status).not_to be_success
      expect(stderr).to include(
        "Release-sensitive changes affect integration_discovery",
        "this is not a catalog publication",
        "differs at: public/llms.txt"
      )
    end
  end
end
