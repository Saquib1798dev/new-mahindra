class AddCheckinTimeToVehicleAvailabilities < ActiveRecord::Migration
  def self.up
    add_column :vehicle_availabilities, :checkin_time, :datetime

    Company
    VehicleAvailability.where(:status => ['booked', 'available']).each do |va|
      va.checkin_time = va.available_date
      va.save!
    end
  end

  def self.down
    remove_column :vehicle_availabilities, :checkin_time
  end
end
