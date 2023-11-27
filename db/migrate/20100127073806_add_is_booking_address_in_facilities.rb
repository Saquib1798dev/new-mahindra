class AddIsBookingAddressInFacilities < ActiveRecord::Migration
  def self.up
    add_column :facilities, :is_booking_address, :boolean, :default => false
  end

  def self.down
    remove_column :facilities, :is_booking_address
  end
end
