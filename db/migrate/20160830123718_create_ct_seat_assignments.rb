class CreateCtSeatAssignments < ActiveRecord::Migration
  def change
    create_table :ct_seat_assignments do |t|
      t.integer :group_id
      t.integer :shift_id
      t.integer :seat_id

      t.timestamps
    end
  end
end
