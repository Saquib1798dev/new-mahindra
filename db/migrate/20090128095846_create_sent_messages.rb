class CreateSentMessages < ActiveRecord::Migration
  def self.up
    create_table :sent_messages do |t|
      t.integer :message_detail_id
      t.string :state, :limit => 10
      t.integer :sender_id

      t.timestamps
    end
  end

  def self.down
    drop_table :sent_messages
  end
end
