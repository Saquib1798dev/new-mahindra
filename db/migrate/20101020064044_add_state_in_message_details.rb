class AddStateInMessageDetails < ActiveRecord::Migration
  def self.up
    add_column :message_details, :state, :string, :limit => 15
    MessageDetail.update_all(:state => 'created')
    add_column :message_details, :state_updater_id, :integer
    add_column :message_details, :state_updated_at, :datetime
  end

  def self.down
    remove_column :message_details, :state_updated_at
    remove_column :message_details, :state_updater_id
    remove_column :message_details, :state
  end
end
