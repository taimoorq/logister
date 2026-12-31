class ApiKey < ApplicationRecord
  include CoalescedLastUsed

  DEFAULT_TOKEN_PREFIX = "logister".freeze

  belongs_to :user
  belongs_to :project
  has_many :ingest_events, dependent: :destroy
  has_many :trace_spans, dependent: :destroy
  has_many :mobile_ingest_tokens, dependent: :destroy

  attr_reader :plain_token

  scope :active, -> { where(revoked_at: nil) }

  before_validation :ensure_uuid
  before_validation :ensure_token_digest, on: :create

  validates :uuid, presence: true, uniqueness: true
  validates :name, presence: true
  validates :token_digest, presence: true, uniqueness: true
  validate :project_must_be_active, on: :create

  def to_param
    uuid
  end

  def revoke!
    update!(revoked_at: Time.current)
  end

  def active?
    revoked_at.nil?
  end

  def self.authenticate(token)
    return nil if token.blank?

    active
      .joins(:project)
      .merge(Project.active)
      .where(projects: { purge_requested_at: nil })
      .includes(:project)
      .find_by(token_digest: digest(token))
  end

  # Makes each project's owner the holder of the keys +user+ has in projects
  # they do not own, in one UPDATE. The keys keep working.
  def self.hand_over_to_project_owners(user)
    where(user_id: user.id)
      .joins(:project)
      .where.not(projects: { user_id: user.id })
      .update_all([ "user_id = projects.user_id, updated_at = ?", Time.current ])
  end

  def self.digest(token)
    Digest::SHA256.hexdigest(token.to_s)
  end

  private

  def ensure_token_digest
    return if token_digest.present?

    @plain_token = generated_plain_token
    self.token_digest = self.class.digest(@plain_token)
  end

  def ensure_uuid
    self.uuid ||= SecureRandom.uuid
  end

  def generated_plain_token
    [ token_prefix, SecureRandom.hex(24) ].join("_")
  end

  def token_prefix
    InstanceConfiguration.value("general.api_key_prefix").presence || DEFAULT_TOKEN_PREFIX
  end

  def project_must_be_active
    return unless project&.archived?

    errors.add(:project, "is archived")
  end
end
