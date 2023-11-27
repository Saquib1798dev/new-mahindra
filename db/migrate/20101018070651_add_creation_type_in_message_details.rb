class AddCreationTypeInMessageDetails < ActiveRecord::Migration
  def self.up
    rename_column :message_details, :message_type, :creation_type
    add_column    :message_details, :message_type, :string, :limit => 30
    add_column    :message_details, :is_task,      :boolean
  end

  def self.down
    remove_column :message_details, :is_task
    remove_column :message_details, :message_type
    rename_column :message_details, :creation_type, :message_type
  end
end
