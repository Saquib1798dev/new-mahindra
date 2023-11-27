class AddFrequencyOfShippingToShipper < ActiveRecord::Migration
  def self.up
    add_column :companies, :frequency_of_shipping, :string
  end

  def self.down
    remove_column :companies, :frequency_of_shipping
  end
end
