class CreateCtSupervisorAssignments < ActiveRecord::Migration
  def change
    create_table :ct_supervisor_assignments do |t|
      t.integer :user_id
      t.integer :group_id
      t.integer :shift_id

      t.timestamps
    end
  end
end
