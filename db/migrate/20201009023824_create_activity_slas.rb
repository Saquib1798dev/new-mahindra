class CreateActivitySlas < ActiveRecord::Migration
  def up
    unless table_exists?(:activity_slas)
      create_table :activity_slas do |t|
        t.integer :company_id
        t.integer :facility_id
        t.string :activity
        t.string :cut_off_time
        t.string :next_activity1
        t.integer :next_activity1_target_days
        t.string :next_activity1_target_time
        t.string :next_activity2
        t.integer :next_activity2_target_days
        t.string :next_activity2_target_time
        t.string :next_activity3
        t.integer :next_activity3_target_days
        t.string :next_activity3_target_time

        t.timestamps
        t.userstamps
      end
    end
  end

  def down
    drop_table :activity_slas if table_exists?(:activity_slas)
  end
end
