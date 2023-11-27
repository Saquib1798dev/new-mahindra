class CreateReceivedMessages < ActiveRecord::Migration
  def self.up
    create_table :received_messages do |t|
      t.integer :message_id
      t.string :state, :limit => 10
      t.integer :recipient_id

      t.timestamps
    end
  end

  def self.down
    drop_table :received_messages
  end
end
