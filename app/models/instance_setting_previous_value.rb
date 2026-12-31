# frozen_string_literal: true

# The saved value one instance setting had before the last save of its group
# (scope). encrypted_value is the ciphertext InstanceSetting held, copied as it
# was; nil means the setting had no saved value then.
class InstanceSettingPreviousValue < ApplicationRecord
  belongs_to :saved_by_user, class_name: "User", optional: true

  validates :scope, :key, presence: true
  validates :key, uniqueness: { scope: :scope }

  self.filter_attributes += [ :encrypted_value ]
end
