class DriverIdToAttachedAndAvailableVehicle < ActiveRecord::Migration
  def up
    AttachedVehicle.update_all(user_id: nil)
    rename_column :attached_vehicles, :user_id, :driver_id
    add_column   :vehicle_availabilities, :driver_id, :integer
    VehicleAvailability.where("length(driver_mobile_number) < 10").update_all(driver_mobile_number: nil, driver_name: nil)
    VehicleAvailability.where("driver_mobile_number is not null").group_by(&:driver_mobile_number).each do |m_num, av_drivers|
      normalized_m_num = TranstechHelper.normalize_phone(m_num)
      if normalized_m_num.length != 12
        VehicleAvailability.where(id: av_drivers).update_all(driver_mobile_number: nil, driver_name: nil)
      else
        d = Driver.where("company_id is null AND mobile_number = ?", normalized_m_num).last
        if d.blank?
          d = Driver.new(name: av_drivers.select(&:driver_name).last.try(:driver_name), mobile_number: normalized_m_num)
          d.save(validate: false)
        end
        VehicleAvailability.where(id: av_drivers).update_all(driver_id: d.try(:id), driver_mobile_number: nil, driver_name: nil) if d.present?
      end
    end
  end

  def down
    rename_column :attached_vehicles, :driver_id, :user_id
    remove_column :vehicle_availabilities, :driver_id
  end
end
