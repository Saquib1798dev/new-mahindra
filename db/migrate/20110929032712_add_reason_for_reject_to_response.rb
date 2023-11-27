class AddReasonForRejectToResponse < ActiveRecord::Migration
  def self.up
    add_column :responses, :reason_for_reject, :string, :limit => 15
    add_column :responses, :reason_for_reject_additional_text, :string
  end

  def self.down
    remove_column :responses, :reason_for_reject
    remove_column :responses, :reason_for_reject_additional_text
  end
end
