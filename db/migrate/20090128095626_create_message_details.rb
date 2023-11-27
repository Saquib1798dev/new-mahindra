class CreateMessageDetails < ActiveRecord::Migration
  def self.up
    create_table :message_details do |t|
      t.string :subject
      t.text :body
      t.string :message_type, :limit => 10
      t.string :messageable_type
      t.integer :messageable_id

      t.timestamps
    end
  end

  def self.down
    drop_table :message_details
  end
end
