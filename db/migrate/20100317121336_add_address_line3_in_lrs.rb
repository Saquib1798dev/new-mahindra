class AddAddressLine3InLrs < ActiveRecord::Migration
  def self.up
    add_column :lrs, :consignor_address_line3, :string, :limit => 50
    add_column :lrs, :consignee_address_line3, :string, :limit => 50
  end

  def self.down
    remove_column :lrs, :consignor_address_line3
    remove_column :lrs, :consignee_address_line3
  end
end
