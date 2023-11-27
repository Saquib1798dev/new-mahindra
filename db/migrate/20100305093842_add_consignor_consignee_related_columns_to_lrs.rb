class AddConsignorConsigneeRelatedColumnsToLrs < ActiveRecord::Migration
  def self.up
    add_column :lrs, :consignor_company_id, :integer
    add_column :lrs, :consignor_company_name, :string, :limit => 150
    
    add_column :lrs, :consignor_address_line1, :string, :limit => 100
    add_column :lrs, :consignor_address_line2, :string, :limit => 100
    add_column :lrs, :consignor_city, :string, :limit => 50
    add_column :lrs, :consignor_state, :string, :limit => 30
    add_column :lrs, :consignor_pin, :string, :limit => 8

    add_column :lrs, :consignor_name, :string, :limit => 100
    add_column :lrs, :consignor_email, :string, :limit => 50
    add_column :lrs, :consignor_phone, :string, :limit => 20

    add_column :lrs, :consignee_company_id, :integer
    add_column :lrs, :consignee_company_name, :string, :limit => 150

    add_column :lrs, :consignee_address_line1, :string, :limit => 100
    add_column :lrs, :consignee_address_line2, :string, :limit => 100
    add_column :lrs, :consignee_city, :string, :limit => 50
    add_column :lrs, :consignee_state, :string, :limit => 30
    add_column :lrs, :consignee_pin, :string, :limit => 8

    add_column :lrs, :consignee_name, :string, :limit => 100
    add_column :lrs, :consignee_email, :string, :limit => 50
    add_column :lrs, :consignee_phone, :string, :limit => 20

  end

  def self.down
    remove_column :lrs, :consignor_company_id
    remove_column :lrs, :consignor_company_name

    remove_column :lrs, :consignor_address_line1
    remove_column :lrs, :consignor_address_line2
    remove_column :lrs, :consignor_city
    remove_column :lrs, :consignor_state
    remove_column :lrs, :consignor_pin

    remove_column :lrs, :consignor_name
    remove_column :lrs, :consignor_email
    remove_column :lrs, :consignor_phone

    remove_column :lrs, :consignee_company_id
    remove_column :lrs, :consignee_company_name

    remove_column :lrs, :consignee_address_line1
    remove_column :lrs, :consignee_address_line2
    remove_column :lrs, :consignee_city
    remove_column :lrs, :consignee_state
    remove_column :lrs, :consignee_pin

    remove_column :lrs, :consignee_name
    remove_column :lrs, :consignee_email
    remove_column :lrs, :consignee_phone
  end
end
