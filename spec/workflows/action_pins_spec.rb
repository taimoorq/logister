# frozen_string_literal: true

require "spec_helper"
require "pathname"
require "yaml"

# Tags and branches move; a commit SHA does not. Add-on repositories call
# addon-impact-check.yml with their own token, so a moved tag in any action it
# uses would run in every add-on's context.
RSpec.describe "Workflow action pins" do
  workflow_dir = Pathname.new(__dir__).join("../../.github/workflows")
  workflows = workflow_dir.glob("*.{yml,yaml}").sort

  pinned_reference = %r{\A[\w.-]+/[\w.-]+(?:/[\w./-]+)?@\h{40}\z}
  uses_line = /\A\s*(?:-\s+)?uses:\s*(?<reference>\S+)(?<rest>.*)\z/
  version_comment = /\A\s+#\s+v?\d+(?:\.\d+)*\s*\z/

  def self.uses_values(node)
    case node
    when Hash
      node.flat_map { |key, value| (key == "uses" ? [ value ] : []) + uses_values(value) }
    when Array
      node.flat_map { |value| uses_values(value) }
    else
      []
    end
  end

  it "finds the workflows" do
    expect(workflows.map { |path| path.basename.to_s }).to include("addon-impact-check.yml", "ci.yml", "release.yml")
  end

  workflows.each do |path|
    describe path.basename.to_s do
      let(:lines) { path.readlines(chomp: true) }
      let(:uses_lines) do
        lines.each_with_index.filter_map do |line, index|
          match = uses_line.match(line)
          [ index + 1, match ] if match
        end
      end

      it "pins every action and reusable workflow to a full commit SHA" do
        references = self.class.uses_values(YAML.safe_load_file(path, aliases: true))
        unpinned = references.reject { |reference| reference.start_with?("./") || reference.match?(pinned_reference) }

        expect(unpinned).to be_empty, "Pin these to a full 40-character commit SHA: #{unpinned.join(', ')}"
        expect(uses_lines.length).to eq(references.length),
          "Write each `uses:` on its own line as `uses: owner/repo@<sha> # vX.Y.Z` so the pin can be read and checked"
      end

      it "records the pinned version beside each SHA" do
        missing = uses_lines.filter_map do |number, match|
          next if match[:reference].start_with?("./")

          "line #{number}: #{lines[number - 1].strip}" unless match[:rest].match?(version_comment)
        end

        expect(missing).to be_empty, "Add a `# vX.Y.Z` comment naming the pinned release: #{missing.join('; ')}"
      end
    end
  end
end
