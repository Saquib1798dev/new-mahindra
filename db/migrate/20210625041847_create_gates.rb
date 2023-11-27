class CreateGates < ActiveRecord::Migration
  def up
    create_table :gates do |t|
      t.string :name
      t.integer :facility_id
      t.boolean :check_in_allowed
      t.boolean :check_out_allowed

      t.timestamps
    end
  end

   def down
    if table_exists?(:gates)
      drop_table :gates
    end
  end
end
