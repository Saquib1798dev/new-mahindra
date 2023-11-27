class AddDeliveryAttemptColumnsManifestLrs < ActiveRecord::Migration
  def up
  	add_column :manifest_lrs, :delivery_attempted, :boolean, :default => false
    add_column :manifest_lrs, :delivery_attempt_reason_code_id, :integer
  end

  def down
  	remove_column :manifest_lrs, :delivery_attempted
  	remove_column :manifest_lrs, :delivery_attempt_reason_code_id
  end
end
