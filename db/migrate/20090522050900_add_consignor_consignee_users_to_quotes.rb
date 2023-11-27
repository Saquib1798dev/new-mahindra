class AddConsignorConsigneeUsersToQuotes < ActiveRecord::Migration
  def self.up
    add_column :quotes, :consignor_user_id, :integer
    add_column :quotes, :consignee_user_id, :integer
  end

  def self.down
    remove_column :quotes, :consignor_user_id
    remove_column :quotes, :consignee_user_id
  end
end
