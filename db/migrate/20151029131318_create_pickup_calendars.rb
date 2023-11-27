class CreatePickupCalendars < ActiveRecord::Migration
  def up
    create_table :pickup_calendars do |t|
      t.integer :facility_id
      t.integer :provided_service_option_id

      t.timestamps
    end

    Calendar.where(calendarable_type: "Facility").each do |calendar|
      facility = Facility.find(calendar.calendarable_id)
      pso_name, pso_id = facility.company.provided_service_option_list(true).first
      pc = PickupCalendar.create(facility_id: facility.id, provided_service_option_id: pso_id)
      calendar.calendarable_type = "PickupCalendar"
      calendar.calendarable_id = pc.id
      calendar.save
    end
  end

  def down
    drop_table :pickup_calendars
  end
end
