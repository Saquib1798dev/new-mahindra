class CreateRostering < ActiveRecord::Migration
  def up
  	create_table :ct_rosterings do |t|
      t.integer  :operator_assignment_id
      t.integer  :shift_id
      t.date     :scheduled_on
      t.timestamps
      t.userstamps
    end
    add_index  :ct_rosterings, [:operator_assignment_id, :shift_id]
  end

  def down
  	drop_table :ct_rosterings
  end
end
