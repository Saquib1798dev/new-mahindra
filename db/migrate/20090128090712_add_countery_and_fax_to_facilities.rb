class AddCounteryAndFaxToFacilities < ActiveRecord::Migration
  def self.up
    add_column :facilities, :country, :string, :limit => 20
    add_column :facilities, :fax_number, :string, :limit => 20
  end

  def self.down
    remove_column :facilities, :country
    remove_column :facilities, :fax_number
  end
end
