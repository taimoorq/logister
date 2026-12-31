# frozen_string_literal: true

module Dev
  # Sample screens that show every shared settings piece with made-up data. The
  # routes exist in development and test only: this is where the pieces are
  # looked at while building, and what the browser specs drive. Choices are kept
  # in the session so a reload shows them; nothing else is stored.
  class SettingsKitController < ApplicationController
    include SettingsFeedback

    DEFAULTS = {
      "name" => "Harbor API",
      "description" => "Public API for the Harbor apps. Rails 8, deployed from main.",
      "related_requests" => "1",
      "role" => "member"
    }.freeze
    ROLES = [ %w[Member member], %w[Admin admin], [ "Owner", "owner" ] ].freeze
    TASK_STEPS = %w[name review].freeze

    before_action :authenticate_user!
    before_action :set_navigation, only: %i[show page save_draft]
    before_action :set_task_frame, only: %i[task advance_task]

    layout :kit_layout

    def show
    end

    def page
      @kit = kit
    end

    def save_draft
      draft = params.expect(draft: %i[name description]).to_h

      if draft["name"].blank?
        @kit = kit.merge(draft)
        @refused = true
        render :page, status: :unprocessable_content
      else
        store(draft)
        flash_settings_banner("#{draft['name']} is saved", "The new name shows on the project list and in alert emails from now on.")
        redirect_to dev_settings_kit_page_path, status: :see_other
      end
    end

    def save_setting
      setting = params.expect(setting: %i[related_requests role]).to_h

      if setting["role"] == "owner"
        render_settings_not_saved("kit_member_sam",
                                  "Not saved. A project has one owner. Choose Member or Admin.",
                                  fallback_location: dev_settings_kit_page_path)
      elsif setting.key?("role")
        store(setting)
        render_settings_saved("kit_member_sam", saved_role_message(setting["role"]), fallback_location: dev_settings_kit_page_path)
      else
        store(setting)
        render_settings_saved("kit_related_requests", fallback_location: dev_settings_kit_page_path)
      end
    end

    def remove
      if params[:what] == "project"
        flash_settings_banner("Nothing was deleted", "This is a sample screen. A real project would now be removed stage by stage.")
      else
        flash_settings_banner("Sam no longer has access to Harbor API", "Their 4 open issues went back to unassigned.")
      end

      redirect_to dev_settings_kit_page_path, status: :see_other
    end

    def task
      @key_name = params[:name].to_s
      render(@step == "review" ? :task_review : :task_name)
    end

    def advance_task
      @key_name = params[:name].to_s.strip

      if @step == "review"
        redirect_to dev_settings_kit_finish_path(name: @key_name), status: :see_other
      elsif @key_name.blank?
        @refused = true
        render :task_name, status: :unprocessable_content
      else
        redirect_to dev_settings_kit_task_path("review", name: @key_name), status: :see_other
      end
    end

    def finish
      @key_name = params[:name].presence || "production-worker"
      @task_frame = task_frame(TaskFrame::FINISHED)
    end

    private

    def kit
      DEFAULTS.merge(session[:settings_kit].to_h.slice(*DEFAULTS.keys))
    end

    def store(values)
      session[:settings_kit] = kit.merge(values.slice(*DEFAULTS.keys))
    end

    def saved_role_message(role)
      role == "admin" ? "Saved. Sam can now manage keys and people" : "Saved. Sam can view and triage issues"
    end

    def kit_layout
      %w[task advance_task finish].include?(action_name) ? "task" : "application"
    end

    def set_navigation
      @navigation = SettingsNavigation.new(
        label: "Settings",
        aria_label: "Sample settings",
        overview_path: dev_settings_kit_path,
        current: action_name == "show" ? :overview : :general,
        groups: [
          SettingsNavigation.group(
            "Project",
            SettingsNavigation.item(:general, "General", dev_settings_kit_page_path, icon: :settings),
            SettingsNavigation.item(:keys, "API keys", dev_settings_kit_task_path("name"), icon: :key)
          ),
          SettingsNavigation.group(
            "Only you",
            SettingsNavigation.item(:notifications, "My notifications", dev_settings_kit_page_path(anchor: "saves-at-once"), icon: :notifications)
          )
        ]
      )
    end

    def set_task_frame
      @step = TASK_STEPS.include?(params[:step]) ? params[:step] : TASK_STEPS.first
      @task_frame = task_frame(@step)
    end

    def task_frame(current)
      TaskFrame.new(
        title: "Create a key",
        exit_to: "Settings",
        exit_path: dev_settings_kit_path,
        crumbs: [ [ "Harbor API", dev_settings_kit_path ], [ "Settings", dev_settings_kit_path ] ],
        steps: [
          TaskFrame.step(:name, "Name it"),
          TaskFrame.step(:review, "Review and create", note: "Creates the key")
        ],
        current: current
      )
    end
  end
end
