class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable, :confirmable,
         :lockable, :timeoutable

  # Declared before the associations so it runs before their dependent: :destroy.
  before_destroy :hand_over_api_keys_in_shared_projects

  has_many :projects, dependent: :destroy
  has_many :api_keys, dependent: :destroy
  has_many :cli_access_tokens, dependent: :destroy
  has_many :cli_device_authorizations, dependent: :destroy
  has_many :project_memberships, dependent: :destroy
  has_many :project_notification_preferences, dependent: :destroy
  has_many :email_notification_deliveries, dependent: :destroy
  has_many :user_notification_dismissals, dependent: :destroy
  has_many :shared_projects, through: :project_memberships, source: :project
  has_many :assigned_error_groups, class_name: "ErrorGroup", foreign_key: :assigned_user_id, dependent: :nullify
  has_many :error_group_assignments_made, class_name: "ErrorGroup", foreign_key: :assigned_by_user_id, dependent: :nullify
  has_many :instance_settings_updated, class_name: "InstanceSetting", foreign_key: :updated_by_user_id, dependent: :nullify
  has_many :instance_setting_changes, foreign_key: :actor_id, dependent: :nullify

  before_validation :ensure_uuid
  before_validation :normalize_name

  validates :name, length: { maximum: 100 }, allow_blank: true
  validates :uuid, presence: true, uniqueness: true

  def application_admin?
    application_admin
  end

  def to_param
    uuid
  end

  def send_devise_notification(notification, *args)
    devise_mailer.send(notification, self, *args).deliver_later
  end

  def accessible_projects
    Project.accessible_to(self)
  end

  def manageable_projects
    Project.manageable_by(self)
  end

  def active_projects
    accessible_projects.active
  end

  def archived_projects
    accessible_projects.archived
  end

  private

  # A key belongs to the project it reports to, not to whoever created it.
  # Without this, deleting an account would delete its keys in other people's
  # projects, and the telemetry those keys delivered. The reset matters: a list
  # of keys loaded earlier would still be destroyed.
  def hand_over_api_keys_in_shared_projects
    ApiKey.hand_over_to_project_owners(self)
    api_keys.reset
  end

  def ensure_uuid
    self.uuid ||= SecureRandom.uuid
  end

  def normalize_name
    self.name = name.to_s.strip.presence
  end
end
