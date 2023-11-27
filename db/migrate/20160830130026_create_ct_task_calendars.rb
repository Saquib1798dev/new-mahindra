class CreateCtTaskCalendars < ActiveRecord::Migration
  def change
    create_table :ct_task_calendars do |t|
      t.integer :task_type_id
      t.integer :customer_id
      t.integer :transporter_id
      t.string :task_priority
      t.string :days
      t.string :shifts

      t.timestamps
    end
  end
end
