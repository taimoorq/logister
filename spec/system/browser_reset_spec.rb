# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Browser reset between system examples", type: :system do
  # Rails sends a fresh session cookie with every signed-in response. If the
  # page an example leaves behind outlives the reset, a request of that page
  # that is answered after the reset signs the browser back in, and the next
  # example runs as the previous example's user. This holds one signed-in
  # request open across the reset, so its response always arrives afterwards.
  it "drops a signed-in response that arrives after the reset" do
    request_reached_app = Queue.new
    gate = Queue.new
    hold_dashboard_requests = ActiveSupport::Notifications.subscribe("start_processing.action_controller") do |*, payload|
      next unless payload[:path] == dashboard_path

      request_reached_app << true
      gate.pop(timeout: 30) # returns once the gate is closed
    end

    sign_in users(:one)
    visit rails_health_check_path
    page.execute_script("fetch(arguments[0])", dashboard_path)
    expect(request_reached_app.pop(timeout: 10)).to be(true)

    # Reset the driver directly: Capybara.reset_sessions! would go on to wait
    # for the held request, which has to stay open until cookies are cleared.
    page.driver.reset!
    gate.close
    page.server.wait_for_pending_requests

    visit root_path
    expect(page).to have_link("Create hosted account", href: new_user_registration_path)
  ensure
    gate.close
    ActiveSupport::Notifications.unsubscribe(hold_dashboard_requests)
  end
end
