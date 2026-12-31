# frozen_string_literal: true

# "Send a test email" with the settings in effect: the same check and the same
# two emails as the last step of Set up email, with nothing to save.
class Admin::EmailTestsController < Admin::SettingsController
  layout "task"

  before_action :set_task_frame

  def show
    @recipient = current_user.email
  end

  def create
    @recipient = params[:recipient].to_s.strip
    unless @recipient.match?(URI::MailTo::EMAIL_REGEXP)
      @recipient_error = "Type the email address to send the test to. No email was sent."
      return render(:show, status: :unprocessable_content)
    end

    outcome = InstanceConfiguration::ServiceCheckRun.call("email", actor: current_user, request_id: request.request_id)
    unless outcome.passed?
      @check_failure = InstanceConfiguration::EmailCheckWords.new(outcome)
      return render(:show, status: :unprocessable_content)
    end

    result = InstanceConfiguration::EmailTest.call(recipient: @recipient, actor: current_user, request_id: request.request_id)
    if result == InstanceConfiguration::EmailTest::SENT
      flash_settings_banner("The test email was sent",
                            "One went straight to #{@recipient} and a second one is in the job queue. Check that both arrive: Logister can’t see that.")
      redirect_to instance_page_path(:email), status: :see_other
    else
      @send_failure = result
      render :show, status: :unprocessable_content
    end
  end

  private

  def set_task_frame
    @task_frame = TaskFrame.new(
      title: "Send a test email",
      exit_to: "Email",
      exit_path: instance_page_path(:email),
      crumbs: [ [ AREA, admin_root_path ], [ "Email", instance_page_path(:email) ] ],
      steps: [ TaskFrame.step(:test, "Send a test email") ]
    )
  end
end
