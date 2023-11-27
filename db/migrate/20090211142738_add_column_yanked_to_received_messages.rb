class AddColumnYankedToReceivedMessages < ActiveRecord::Migration
  def self.up
    add_column :received_messages, :yanker_id, :integer
  end

  def self.down
    remove_column :received_messages, :yanker_id
  end
end
