# frozen_string_literal: true

# "Create or repair the tables" on the Analytics store page.
class Admin::AnalyticsTablesController < Admin::SettingsController
  def create
    if InstanceConfiguration::AnalyticsTables.prepare!(actor: current_user, request_id: request.request_id)
      flash_settings_banner("The ClickHouse tables are ready", "What was missing was added and no event was deleted. Check ClickHouse next.")
      redirect_to instance_page_path(:analytics), status: :see_other
    else
      redirect_to instance_page_path(:analytics), status: :see_other,
                  alert: "The tables weren’t repaired. Check that ClickHouse is running and that the account may change tables. No setting changed."
    end
  end
end
