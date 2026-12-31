# frozen_string_literal: true

class Admin::OverviewController < Admin::SettingsController
  def show
    @finish_setup = Installation.current.then { |installation| installation.onboarding_required? && !installation.complete? }
  end
end
