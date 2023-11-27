class CreateCtOperatorAssignments < ActiveRecord::Migration
  def change
    create_table :ct_operator_assignments do |t|
      t.integer :operator_id
      t.date :as_on
      t.integer :shift_id
      t.integer :seat_id
      t.datetime :checkin_at
      t.datetime :checkout_at

      t.timestamps
    end
  end
end
