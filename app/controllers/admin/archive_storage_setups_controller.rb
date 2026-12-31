# frozen_string_literal: true

# "Set up S3 storage" in two steps. The bucket and its key are tried out on the
# typed values; everything is saved together once that works.
class Admin::ArchiveStorageSetupsController < Admin::SettingsTaskController
  SERVICE = "archive_storage.service"
  BUCKET = %w[archive_storage.bucket archive_storage.region archive_storage.endpoint archive_storage.force_path_style].freeze
  ACCESS = %w[archive_storage.access_key_id archive_storage.secret_access_key].freeze

  before_action :require_changeable_service

  def show
    return finish if @step == :done
    return redirect_to(step_path(:bucket)) if @step == :access && candidate("archive_storage.bucket").blank?

    render @step
  end

  def update
    @step == :bucket ? save_bucket : check_and_save
  end

  private

  def task_title = "Set up S3 storage"

  def task_page = :archive_storage

  def task_path = admin_archive_storage_setup_path

  def steps
    [ TaskFrame.step(:bucket, "Bucket"), TaskFrame.step(:access, "Access key", note: "Checks and saves") ]
  end

  # With the choice locked to local disk there is nothing this task could change.
  def require_changeable_service
    entry = InstanceConfiguration.entry(SERVICE)
    return unless entry.environment_override? && entry.effective_value != "s3"

    redirect_to instance_page_path(:archive_storage),
                alert: "Your deploy’s environment keeps archives on local disk with #{entry.active_environment_key}. Set it to s3 there and restart, then set up the bucket."
  end

  def save_bucket
    @typed = typed_values(BUCKET)
    @errors["archive_storage.bucket"] = "Type the name of the bucket." if @typed.key?("archive_storage.bucket") && @typed["archive_storage.bucket"].blank?
    find_problems("archive_storage", BUCKET) if @errors.empty?
    return render(:bucket, status: :unprocessable_content) if @errors.any?

    draft.store!(@typed)
    draft.store!(SERVICE => "s3") unless InstanceConfiguration.entry(SERVICE).environment_override?
    redirect_to step_path(:access), status: :see_other
  end

  def check_and_save
    @typed = typed_values(ACCESS)
    ACCESS.each do |key|
      next if @typed[key].present? || (InstanceConfiguration.entry(key).secret? && candidate(key).present?) || InstanceConfiguration.entry(key).environment_override?

      @errors[key] = "Type #{InstanceConfiguration::Wording.in_a_sentence(key)} for this bucket."
    end
    find_problems("archive_storage", ACCESS) if @errors.empty?
    draft.store!(@typed.reject { |key, _| @errors.key?(key) })
    return render(:access, status: :unprocessable_content) if @errors.any?

    outcome = run_check("archive_storage")
    unless outcome.passed?
      @check_words = InstanceConfiguration::CheckWords.new(outcome)
      return render(:access, status: :unprocessable_content)
    end

    save_draft!
    redirect_to step_path(:done), status: :see_other
  end

  def finish
    unless InstanceConfiguration.value(SERVICE) == "s3" && instance_overview.page(:archive_storage).state == :working
      return redirect_to(instance_page_path(:archive_storage))
    end

    @bucket = InstanceConfiguration.value("archive_storage.bucket")
    render :done
  end
end
