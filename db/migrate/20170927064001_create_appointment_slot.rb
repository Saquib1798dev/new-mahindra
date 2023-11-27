class CreateAppointmentSlot < ActiveRecord::Migration
  def self.up
  	create_table :appointment_slots do |t|
      t.integer :company_id
      t.string  :name
      t.string  :slot_from, default: "09:00", limit: 5
      t.string  :slot_to,   default: "18:00", limit: 5
      t.float   :cut_off

      t.userstamps
      t.timestamps
    end
    add_column :companies, :appointment_lead_days, :integer
    add_column :transport_order_extensions, :appointment_slot_id, :integer
    add_column :transport_order_extensions, :appointment_slot_date, :date
  end

  def self.down
  	drop_table :appointment_slots
    remove_column :companies, :appointment_lead_days
    remove_column :transport_order_extensions, :appointment_slot_id
  	remove_column :transport_order_extensions, :appointment_slot_date
  end
end
