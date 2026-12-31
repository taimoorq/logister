# frozen_string_literal: true

# Sends the addresses instance settings had before to the pages that took over.
# It asks for an administrator first, as those addresses always did.
class Admin::FormerAddressesController < Admin::BaseController
  def index
    redirect_to admin_root_path, status: :moved_permanently
  end

  def show
    page = InstanceConfiguration::Pages.for_section(params[:section])
    raise ActiveRecord::RecordNotFound unless page

    redirect_to admin_settings_page_path(page.slug), status: :moved_permanently
  end
end
