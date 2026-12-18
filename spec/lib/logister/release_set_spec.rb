# frozen_string_literal: true

require "rails_helper"
require "tmpdir"
require "fileutils"

RSpec.describe Logister::ReleaseSet do
  let(:release_set_path) { Rails.root.join("config/release-sets/v3.6.yml") }

  it "keeps a historical release set structurally valid after VERSION advances" do
    release_set = described_class.new(repo_root: Rails.root, release_set_path: release_set_path).validate!

    expect(release_set.dig("backend", "version")).to eq("3.6")
  end

  it "validates every ecosystem component and its independent target version" do
    release_set = described_class.new(repo_root: Rails.root, release_set_path: release_set_path).validate!

    addons = YAML.safe_load_file(Rails.root.join("config/ecosystem.yml")).fetch("addons")
    listed = addons.reject { |_, addon| addon["listed_from"] && Gem::Version.new(addon["listed_from"]) > Gem::Version.new("3.6") }

    expect(release_set.dig("backend", "version")).to eq("3.6")
    expect(release_set.fetch("components").keys).to match_array(listed.keys)
    expect(release_set.dig("components", "logister-android")).to include(
      "baseline_version" => "0.3.0",
      "target_version" => "0.4.0",
      "bump" => "minor",
      "release_required" => true
    )
  end

  it "does not compare historical targets with a later published catalog" do
    with_catalog("logister-android", "99.0.0") do |root|
      expect { described_class.new(repo_root: root, release_set_path: release_set_path).validate! }.not_to raise_error
    end
  end

  it "rejects a published add-on outside the current release set" do
    with_catalog("logister-android", "99.0.0") do |root|
      path = Rails.root.join("config/release-sets/v#{Rails.root.join('VERSION').read.strip}.yml")
      expect { described_class.new(repo_root: root, release_set_path: path).validate! }
        .to raise_error(described_class::ValidationError, /Published logister-android version .* is outside this release set/)
    end
  end

  it "rejects a published backend newer than the current release target" do
    with_catalog("backend", "99.0.0") do |root|
      path = Rails.root.join("config/release-sets/v#{Rails.root.join('VERSION').read.strip}.yml")
      expect { described_class.new(repo_root: root, release_set_path: path).validate! }
        .to raise_error(described_class::ValidationError, /Published backend version .* is invalid for target/)
    end
  end

  it "rejects a target that does not match its declared bump" do
    with_release_set("logister-android", "target_version", "0.3.1") do |path|
      expect { described_class.new(repo_root: Rails.root, release_set_path: path).validate! }
        .to raise_error(described_class::ValidationError, /is not a minor bump/)
    end
  end

  it "requires every version change to be released" do
    with_release_set("logister-js", "release_required", false) do |path|
      expect { described_class.new(repo_root: Rails.root, release_set_path: path).validate! }
        .to raise_error(described_class::ValidationError, /changes version but is not release_required/)
    end
  end

  it "rejects local paths and credential material from public release metadata" do
    local_path = "Read /#{"Users"}/example/private release notes for "
    fake_credential = "github_#{"pat"}_abcdefghijklmnopqrstuvwxyz123456"
    with_release_set("logister-ios", "reason", "#{local_path}#{fake_credential}") do |path|
      expect { described_class.new(repo_root: Rails.root, release_set_path: path).validate! }
        .to raise_error(described_class::ValidationError, /credential|local user path/)
    end
  end

  describe "an add-on that joins the ecosystem at a backend release" do
    let(:current_set_path) { Rails.root.join("config/release-sets/v#{Rails.root.join('VERSION').read.strip}.yml") }
    let(:new_addon) do
      {
        "repository" => "example/logister-new",
        "listed_from" => "3.7.0",
        "version_source" => { "path" => "package.json", "format" => "json_version" },
        "channels" => %w[npm github_release]
      }
    end
    let(:new_component) do
      {
        "repository" => "example/logister-new",
        "baseline_version" => "0.0.0",
        "target_version" => "0.1.0",
        "bump" => "minor",
        "release_required" => true,
        "reason" => "First public release of the add-on.",
        "channels" => %w[npm github_release]
      }
    end

    it "lists logister-mcp from 4.2.0 and keeps it out of the verified catalog until it is released" do
      manifest = YAML.safe_load_file(Rails.root.join("config/ecosystem.yml")).dig("addons", "logister-mcp")
      release_set = YAML.safe_load_file(Rails.root.join("config/release-sets/v4.2.0.yml"))

      expect(manifest).to include("repository" => "taimoorq/logister-mcp", "listed_from" => "4.2.0", "channels" => %w[npm github_release])
      expect(release_set.dig("components", "logister-mcp")).to include(
        "baseline_version" => "0.0.0",
        "target_version" => "0.1.0",
        "bump" => "minor",
        "release_required" => true
      )
      expect(YAML.safe_load_file(Rails.root.join("config/release-sets/v4.1.3.yml")).fetch("components")).not_to have_key("logister-mcp")
    end

    it "keeps every checked-in release set valid" do
      Rails.root.glob("config/release-sets/*.yml").each do |path|
        expect { described_class.new(repo_root: Rails.root, release_set_path: path).validate! }.not_to raise_error, path.basename.to_s
      end
    end

    it "does not require a set of an earlier backend release to list it" do
      with_addon(new_addon) do |root|
        expect { described_class.new(repo_root: root, release_set_path: release_set_path).validate! }.not_to raise_error
      end
    end

    it "rejects a set of an earlier backend release that lists it" do
      with_addon(new_addon) do |root|
        with_component(release_set_path, "logister-new", new_component) do |path|
          expect { described_class.new(repo_root: root, release_set_path: path).validate! }
            .to raise_error(described_class::ValidationError, /contains unknown add-ons: logister-new/)
        end
      end
    end

    it "requires every set from that backend release on to list it" do
      with_addon(new_addon.merge("listed_from" => "3.6")) do |root|
        expect { described_class.new(repo_root: root, release_set_path: release_set_path).validate! }
          .to raise_error(described_class::ValidationError, /omits ecosystem add-ons: logister-new/)
      end
    end

    it "rejects a listed_from that is not a backend version" do
      with_addon(new_addon.merge("listed_from" => "soon")) do |root|
        expect { described_class.new(repo_root: root, release_set_path: release_set_path).validate! }
          .to raise_error(described_class::ValidationError, /logister-new listed_from must be a backend version/)
      end
    end

    it "lets a first release be absent from the verified catalog" do
      with_addon(new_addon.merge("listed_from" => current_version)) do |root|
        with_component(current_set_path, "logister-new", new_component) do |path|
          expect { described_class.new(repo_root: root, release_set_path: current_named(root, path)).validate! }.not_to raise_error
        end
      end
    end

    it "accepts only the released target of a first release in the verified catalog" do
      with_addon(new_addon.merge("listed_from" => current_version)) do |root|
        with_component(current_set_path, "logister-new", new_component) do |path|
          catalog_path = root.join("config/ecosystem-versions.json")
          catalog = JSON.parse(catalog_path.read)

          catalog.fetch("addons")["logister-new"] = { "version" => "0.1.0" }
          catalog_path.write(JSON.generate(catalog))
          expect { described_class.new(repo_root: root, release_set_path: current_named(root, path)).validate! }.not_to raise_error

          catalog.fetch("addons")["logister-new"] = { "version" => "0.0.0" }
          catalog_path.write(JSON.generate(catalog))
          expect { described_class.new(repo_root: root, release_set_path: current_named(root, path)).validate! }
            .to raise_error(described_class::ValidationError, /Published logister-new version "0.0.0" is outside this release set/)
        end
      end
    end

    it "still requires a released add-on to be in the verified catalog" do
      with_addon(new_addon.merge("listed_from" => current_version)) do |root|
        with_component(current_set_path, "logister-new", new_component.merge("baseline_version" => "0.1.0", "target_version" => "0.2.0")) do |path|
          expect { described_class.new(repo_root: root, release_set_path: current_named(root, path)).validate! }
            .to raise_error(described_class::ValidationError, /Published version catalog omits add-ons: logister-new/)
        end
      end
    end

    it "rejects listing an unreleased add-on without releasing it" do
      unreleased = new_component.merge("target_version" => "0.0.0", "bump" => "none", "release_required" => false)
      with_addon(new_addon.merge("listed_from" => current_version)) do |root|
        with_component(current_set_path, "logister-new", unreleased) do |path|
          expect { described_class.new(repo_root: root, release_set_path: current_named(root, path)).validate! }
            .to raise_error(described_class::ValidationError, /logister-new has no public release yet, so this set must release it/)
        end
      end
    end

    def current_version
      Rails.root.join("VERSION").read.strip
    end

    # The catalog is compared only with the set named after VERSION.
    def current_named(root, path)
      target = root.join("config/release-sets/v#{current_version}.yml")
      FileUtils.mkdir_p(target.dirname)
      FileUtils.cp(path, target)
      target
    end

    def with_addon(addon)
      Dir.mktmpdir("logister-release-addon") do |directory|
        root = Pathname(directory)
        FileUtils.cp(Rails.root.join("VERSION"), root.join("VERSION"))
        FileUtils.mkdir_p(root.join("config"))
        %w[ecosystem.yml ecosystem-versions.json release-impact].each do |entry|
          FileUtils.cp_r(Rails.root.join("config", entry), root.join("config", entry))
        end
        manifest_path = root.join("config/ecosystem.yml")
        manifest = YAML.safe_load_file(manifest_path)
        manifest.fetch("addons")["logister-new"] = addon
        manifest_path.write(YAML.dump(manifest))
        yield root
      end
    end

    def with_component(source_path, id, component)
      release_set = YAML.safe_load_file(source_path, permitted_classes: [], permitted_symbols: [], aliases: false)
      release_set.fetch("components")[id] = component
      Dir.mktmpdir("logister-release-set") do |directory|
        path = Pathname(directory).join("release-set.yml")
        path.write(YAML.dump(release_set))
        yield path
      end
    end
  end

  def with_catalog(component, version)
    Dir.mktmpdir("logister-release-catalog") do |directory|
      root = Pathname(directory)
      FileUtils.cp(Rails.root.join("VERSION"), root.join("VERSION"))
      FileUtils.mkdir_p(root.join("config"))
      %w[ecosystem.yml ecosystem-versions.json release-impact].each do |entry|
        FileUtils.cp_r(Rails.root.join("config", entry), root.join("config", entry))
      end
      path = root.join("config/ecosystem-versions.json")
      catalog = JSON.parse(path.read)
      entry = component == "backend" ? catalog.fetch("backend") : catalog.fetch("addons").fetch(component)
      entry["version"] = version
      path.write(JSON.generate(catalog))
      yield root
    end
  end

  def with_release_set(component, key, value)
    release_set = YAML.safe_load_file(release_set_path, permitted_classes: [], permitted_symbols: [], aliases: false)
    release_set.fetch("components").fetch(component)[key] = value
    Dir.mktmpdir("logister-release-set") do |directory|
      path = Pathname(directory).join("release-set.yml")
      path.write(YAML.dump(release_set))
      yield path
    end
  end
end
