class AddConsignorConsigneeUserColumnsInRequest < ActiveRecord::Migration
  def up
    add_column :requests, :consignor_name, :string, :limit => 100 
    add_column :requests, :consignor_email, :string, :limit => 50 
    add_column :requests, :consignor_phone, :string, :limit => 20 
    add_column :requests, :consignee_name, :string, :limit => 100 
    add_column :requests, :consignee_email, :string, :limit => 50 
    add_column :requests, :consignee_phone, :string, :limit => 20 
  end

  def down
    remove_column :requests, :consignor_name
    remove_column :requests, :consignor_email
    remove_column :requests, :consignor_phone
    remove_column :requests, :consignee_name
    remove_column :requests, :consignee_email
    remove_column :requests, :consignee_phone
  end
end
