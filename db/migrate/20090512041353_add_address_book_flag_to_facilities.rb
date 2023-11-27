class AddAddressBookFlagToFacilities < ActiveRecord::Migration
  def self.up
    add_column :facilities, :is_address_book, :boolean
  end

  def self.down
    remove_column :facilities, :is_address_book
  end
end
