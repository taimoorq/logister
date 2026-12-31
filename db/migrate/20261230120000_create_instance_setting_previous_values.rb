# frozen_string_literal: true

# Holds the saved values a group of instance settings had before its last
# save, so that save can be undone once. Email is the first group to use it.
# A value is stored as the same ciphertext instance_settings holds. A row with
# no value means the setting had nothing saved at the time.
class CreateInstanceSettingPreviousValues < ActiveRecord::Migration[8.1]
  def change
    create_table :instance_setting_previous_values do |t|
      t.string :scope, null: false
      t.string :key, null: false
      t.text :encrypted_value
      t.references :saved_by_user, foreign_key: { to_table: :users, on_delete: :nullify }
      t.timestamps
    end
    add_index :instance_setting_previous_values, [ :scope, :key ], unique: true
  end
end
