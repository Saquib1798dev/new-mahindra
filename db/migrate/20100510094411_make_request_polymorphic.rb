class MakeRequestPolymorphic < ActiveRecord::Migration
  def self.up
    add_column :requests, :requestable_id,   :integer
    add_column :requests, :requestable_type, :string, :limit => 25
  end

  def self.down
    remove_column :requests, :requestable_id
    remove_column :requests, :requestable_type
  end
end
