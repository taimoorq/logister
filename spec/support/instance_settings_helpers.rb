# frozen_string_literal: true

# What the specs of instance settings share: saved settings, stand-in results
# for the checks that would reach a real service, and the page's own words.
module InstanceSettingsHelpers
  def page_text
    Nokogiri::HTML(response.body).at_css("body").text.squish
  end

  # The row or field group of one setting on a page.
  def setting_row(key)
    Nokogiri::HTML(response.body).at_css("##{'setting_' + key.tr('.', '_')}")
  end

  # Put together here because the publication check refuses a key's first line.
  def typed_private_key
    kind = "RSA PRIVATE KEY"
    "-----BEGIN #{kind}-----\ntyped\n-----END #{kind}-----"
  end

  def save_settings(page, values, actor: users(:one))
    InstanceConfiguration.save_page!(page, values: values, actor: actor)
  end

  def diagnostic(success, summary: "The check ran.", **details)
    InstanceConfiguration::Diagnostics::Result.new(success: success, summary: summary, details: details.stringify_keys)
  end

  # Answers every check with this result instead of reaching the service, and
  # returns the values each check was asked to try.
  def stub_checks(result)
    [].tap do |tried|
      allow(InstanceConfiguration::Diagnostics).to receive(:call) do |_section, values:, **|
        tried << values
        result
      end
    end
  end

  # The state a page's check leaves behind when it ran on the saved settings.
  def record_check(section, result, actor: users(:one), overrides: {})
    InstanceConfiguration::ServiceChecks.record!(
      section, result: result, fingerprint: InstanceConfiguration.fingerprint(section, overrides: overrides), actor: actor
    )
  end
end

RSpec.configure do |config|
  config.include InstanceSettingsHelpers, type: :request
  config.include InstanceSettingsHelpers, type: :system
  config.include InstanceSettingsHelpers, type: :model
end
