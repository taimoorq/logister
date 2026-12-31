# frozen_string_literal: true

# Holds what an administrator typed in the earlier steps of a settings task
# (Set up email, for example) until the last step checks and saves it. Values
# are the same ciphertext instance_settings holds, so a password never travels
# back to the browser between steps. Each person has their own draft.
class CreateInstanceSettingDrafts < ActiveRecord::Migration[8.1]
  def change
    create_table :instance_setting_drafts do |t|
      t.references :user, null: false, index: false, foreign_key: { on_delete: :cascade }
      t.string :task, null: false
      t.string :key, null: false
      t.text :encrypted_value, null: false
      t.timestamps
    end
    add_index :instance_setting_drafts, [ :user_id, :task, :key ], unique: true
    add_index :instance_setting_drafts, :updated_at
  end
end
