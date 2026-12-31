# frozen_string_literal: true

# One value typed in a settings task and not saved yet. InstanceConfiguration::TaskDraft
# reads and writes these; nothing else should.
class InstanceSettingDraft < ApplicationRecord
  belongs_to :user

  validates :task, :key, :encrypted_value, presence: true
  validates :key, uniqueness: { scope: [ :user_id, :task ] }

  self.filter_attributes += [ :encrypted_value ]
end
