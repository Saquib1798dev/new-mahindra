class AddAdditionalAttributesToQuotes < ActiveRecord::Migration
  def self.up
    add_column :quotes, :pickup_area,       :string
    add_column :quotes, :delivery_area,     :string
    add_column :quotes, :payment_mode,      :string
    add_column :quotes, :additional_notes,  :string
    add_column :quotes, :additional_email,  :string
    add_column :quotes, :additional_mobile, :integer
    add_column :quotes, :consignment_value, :integer
  end

  def self.down
    remove_column :quotes, :pickup_area,       :string
    remove_column :quotes, :delivery_area,     :string
    remove_column :quotes, :payment_mode,      :string
    remove_column :quotes, :additional_notes,  :string
    remove_column :quotes, :additional_email,  :string
    remove_column :quotes, :additional_mobile, :integer
    remove_column :quotes, :consignment_value, :integer
  end
end
