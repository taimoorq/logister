# frozen_string_literal: true

# "Set up email" in three steps. Nothing is saved until the last one has checked
# the server and the sign-in; then it saves and sends two test emails.
class Admin::EmailSetupsController < Admin::SettingsTaskController
  SERVER = %w[email.smtp_address email.ses_region email.smtp_port general.email_from].freeze
  SIGN_IN = %w[email.smtp_username email.smtp_password email.starttls].freeze

  helper_method :provider, :provider_locked?, :server_in_draft, :sender_in_draft, :candidate_username, :recipient

  def show
    return finish if @step == :done
    return redirect_to(step_path(:sign_in)) if @step == :test && sign_in_missing?

    @send_failure = InstanceConfiguration::EmailTest.latest_outcome if @step == :test && draft.empty?
    render @step
  end

  def update
    return redirect_to(step_path(:sign_in), status: :see_other) if @step == :test && sign_in_missing?

    case @step
    when :server then save_server
    when :sign_in then save_sign_in
    else params[:operation] == "save" ? save_without_testing : check_save_and_test
    end
  end

  private

  def task_title = "Set up email"

  def task_page = :email

  def task_path = admin_email_setup_path

  def steps
    [
      TaskFrame.step(:server, "Server"),
      TaskFrame.step(:sign_in, "Sign-in"),
      TaskFrame.step(:test, "Check and test", note: "Sends 2 emails")
    ]
  end

  # --- Server --------------------------------------------------------------

  def save_server
    @typed = typed_values(SERVER)
    @typed["email.smtp_address"] = address_for_provider unless provider_locked?
    find_server_problems
    return render(:server, status: :unprocessable_content) if @errors.any?

    draft.store!(@typed)
    redirect_to step_path(:sign_in), status: :see_other
  end

  def find_server_problems
    if provider == "smtp" && !provider_locked? && @typed["email.smtp_address"].blank?
      @errors["email.smtp_address"] = "Type the address of your mail server, such as smtp.example.com."
    elsif @typed["email.smtp_address"].to_s.match?(%r{[\s/:@]})
      @errors["email.smtp_address"] = "Type only the server’s name, such as smtp.example.com. The port has its own field."
    end
    if @typed.key?("general.email_from") && !@typed["general.email_from"].match?(URI::MailTo::EMAIL_REGEXP)
      @errors["general.email_from"] = "Type an email address, such as alerts@example.com."
    end
    port = @typed["email.smtp_port"]
    problem = InstanceConfiguration::ProblemWords.number_problem("email.smtp_port", port)
    @errors["email.smtp_port"] = problem if problem
  end

  # Amazon SES needs no typed address: Logister works it out from the region. An
  # address that already says the same is kept, so the saved password still fits.
  def address_for_provider
    return @typed["email.smtp_address"].to_s unless provider == "ses"

    region = @typed["email.ses_region"].presence || candidate("email.ses_region")
    saved = InstanceSettingsForm.shown_value(InstanceConfiguration.entry("email.smtp_address"))
    saved == "email-smtp.#{region}.amazonaws.com" ? saved : ""
  end

  # "ses" or "smtp": what was just chosen, else what the settings say.
  def provider
    chosen = params[:provider].to_s
    return chosen if chosen.in?(%w[ses smtp])

    address = candidate("email.smtp_address").to_s
    address.blank? || address.end_with?(".amazonaws.com") ? "ses" : "smtp"
  end

  def provider_locked?
    InstanceConfiguration.entry("email.smtp_address").environment_override?
  end

  # --- Sign-in -------------------------------------------------------------

  def save_sign_in
    @typed = typed_values(SIGN_IN)
    if @typed.key?("email.smtp_username") && @typed["email.smtp_username"].blank?
      @errors["email.smtp_username"] = "Type the username your provider gave you for SMTP."
    end
    if @typed["email.smtp_password"].blank? && candidate("email.smtp_password").blank?
      @errors["email.smtp_password"] = "Type the password your provider gave you for SMTP."
    end
    find_problems("email", SIGN_IN) if @errors.empty?

    if @errors.any?
      # A typed password can't be shown again, so it is kept even now.
      draft.store!(@typed.slice("email.smtp_password")) unless @errors.key?("email.smtp_password")
      return render(:sign_in, status: :unprocessable_content)
    end

    draft.store!(@typed)
    redirect_to step_path(:test), status: :see_other
  end

  def sign_in_missing?
    candidate("email.smtp_username").blank? || candidate("email.smtp_password").blank?
  end

  # --- Check and test ------------------------------------------------------

  def check_save_and_test
    unless recipient.match?(URI::MailTo::EMAIL_REGEXP)
      @errors[:recipient] = "Type the email address to send the test to. Nothing was checked or saved."
      return render(:test, status: :unprocessable_content)
    end

    outcome = run_check("email")
    unless outcome.passed?
      @check_failure = InstanceConfiguration::EmailCheckWords.new(outcome)
      return render(:test, status: :unprocessable_content)
    end

    changed = draft.values.any?
    save_draft! if changed
    result = InstanceConfiguration::EmailTest.call(recipient: recipient, actor: current_user, request_id: request.request_id)

    if result == InstanceConfiguration::EmailTest::SENT
      session[:email_setup] = { "recipient" => recipient, "changed" => changed }
      redirect_to step_path(:done), status: :see_other
    else
      @send_failure = result
      render :test, status: :unprocessable_content
    end
  end

  def save_without_testing
    problems = InstanceConfiguration::CandidateCheck.call("email", values: draft.values).problems
    if problems.any?
      @save_problems = InstanceConfiguration::ProblemWords.by_setting(problems)
      return render(:test, status: :unprocessable_content)
    end
    if draft.empty?
      flash_settings_banner("Nothing changed", "The email settings are the ones you had.")
    else
      save_draft!
      flash_settings_banner("Email settings saved without a test",
                            "Email shows as Not checked until a test passes. Restart the web and worker processes so all of them use the new settings.")
    end
    redirect_to instance_page_path(:email), status: :see_other
  end

  # Shown only while it is true: the latest test ran on these settings and passed.
  def finish
    unless InstanceConfiguration::EmailTest.latest_outcome == InstanceConfiguration::EmailTest::SENT && draft.empty?
      return redirect_to(instance_page_path(:email))
    end

    details = session[:email_setup].to_h
    @recipient = details["recipient"].presence
    @settings_changed = details["changed"] != false
    render :done
  end

  # --- What the last step shows --------------------------------------------

  def recipient
    @recipient ||= (params[:recipient] || current_user.email).to_s.strip
  end

  def server_in_draft
    candidate("email.smtp_address").presence || "email-smtp.#{candidate('email.ses_region')}.amazonaws.com"
  end

  def candidate_username
    candidate("email.smtp_username")
  end

  def sender_in_draft
    candidate("general.email_from")
  end
end
