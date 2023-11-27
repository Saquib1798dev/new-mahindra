class CreateTaskRules < ActiveRecord::Migration
  def change
    create_table :task_rules do |t|
      t.string :event_type
      t.string :entity_type
      t.integer :sequence
      t.integer :condition_id
      t.integer :shipx_customer_id
      t.integer :task_type_id
      t.string  :activity
      t.string  :assigned_to_facility_type
      t.integer :auto_hold_type_id
      t.integer :creator_id
      t.integer :updater_id

      t.timestamps
    end
  end
end
