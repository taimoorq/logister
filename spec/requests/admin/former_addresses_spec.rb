# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Former addresses of instance settings", type: :request do
  before do
    users(:one).update!(application_admin: true)
    sign_in users(:one)
  end

  it "sends the old overview to the new one" do
    get "/admin/installation"

    expect(response).to have_http_status(:moved_permanently)
    expect(response).to redirect_to("/admin")
  end

  {
    "general" => "/admin/instance",
    "background-jobs" => "/admin/jobs",
    "email" => "/admin/email",
    "clickhouse" => "/admin/analytics",
    "archive-storage" => "/admin/archive-storage",
    "github" => "/admin/github",
    "authentication" => "/admin/sign-up",
    "public-site" => "/admin/site",
    "observability" => "/admin/monitoring"
  }.each do |section, page|
    it "sends #{section} to #{page}, with hyphens or underscores" do
      [ section, section.underscore ].uniq.each do |spelling|
        get "/admin/installation/#{spelling}"

        expect(response).to have_http_status(:moved_permanently)
        expect(response).to redirect_to(page)
      end

      follow_redirect!
      expect(response).to have_http_status(:ok)
    end
  end

  it "covers every section there is" do
    InstanceConfiguration::Registry.sections.each do |section|
      get "/admin/installation/#{section.slug}"

      expect(response).to have_http_status(:moved_permanently), section.slug
    end
  end

  it "does not find a section that never existed" do
    get "/admin/installation/nothing"

    expect(response).to have_http_status(:not_found)
  end
end
