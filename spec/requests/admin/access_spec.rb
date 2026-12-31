# frozen_string_literal: true

require "rails_helper"

# Who may open instance settings: administrators, at every address and with
# every verb. The addresses come from the router, so a new one is covered too.
RSpec.describe "Access to instance settings", type: :request do
  ADMIN_ROUTES = Rails.application.routes.routes.filter_map do |route|
    spec = route.path.spec.to_s.delete_suffix("(.:format)")
    verb = route.verb.to_s
    next unless spec.match?(%r{\A/admin(/|\z)}) && %w[GET POST PATCH DELETE].include?(verb)

    [ verb, spec, route.requirements ]
  end.freeze

  # One value per segment that the route's own rules accept.
  def admin_path(spec, requirements)
    spec.gsub(/:([a-z_]+)/) do
      name = Regexp.last_match(1).to_sym
      next users(:two).uuid if name == :uuid

      %w[address server bucket app connect email general].find { |value| !requirements[name].is_a?(Regexp) || requirements[name].match?(value) }
    end
  end

  def outcomes
    ADMIN_ROUTES.to_h do |verb, spec, requirements|
      public_send(verb.downcase, admin_path(spec, requirements))
      [ "#{verb} #{spec}", yield ]
    end
  end

  it "knows every address of the area" do
    expect(ADMIN_ROUTES.size).to be > 25
    expect(ADMIN_ROUTES.map(&:first).uniq).to contain_exactly("GET", "POST", "PATCH", "DELETE")
  end

  it "sends a signed-out visitor to sign in from every address" do
    results = outcomes { response.redirect? && response.location.end_with?(new_user_session_path) }

    expect(results.reject { |_address, refused| refused }).to be_empty
  end

  it "sends someone who is no administrator away from every address, and changes nothing" do
    sign_in users(:two)

    expect do
      results = outcomes { response.redirect? && URI(response.location).path == root_path && flash[:alert] == "Admin access is required." }
      expect(results.reject { |_address, refused| refused }).to be_empty
    end.not_to change { [ User.count, Installation.where.not(claimed_at: nil).count, InstanceSetting.count, InstanceSettingChange.count ] }
  end

  it "does not offer someone who is no administrator a way in" do
    sign_in users(:two)
    get dashboard_path

    expect(response.body).not_to include('href="/admin"')
  end

  it "opens for an administrator named in the database or in LOGISTER_ADMIN_EMAILS" do
    original = ENV["LOGISTER_ADMIN_EMAILS"]
    ENV["LOGISTER_ADMIN_EMAILS"] = users(:two).email
    sign_in users(:two)
    get admin_root_path
    expect(response).to have_http_status(:ok)

    ENV.delete("LOGISTER_ADMIN_EMAILS")
    get admin_root_path
    expect(response).to redirect_to(root_path)

    users(:two).update!(application_admin: true)
    get admin_root_path
    expect(response).to have_http_status(:ok)
  ensure
    ENV["LOGISTER_ADMIN_EMAILS"] = original
  end
end
