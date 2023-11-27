class CreateOperationalReasonTable < ActiveRecord::Migration
  def up
  	create_table :operational_reasons do |t|
  		t.integer :event_id
  		t.string :operationable_type
      t.integer :operationable_id
  		t.integer :reason_code_id
      t.string  :reason_code
  		t.datetime :occurred_at
      t.userstamps
  		t.timestamps
  	end
    add_index :operational_reasons, :operationable_type
    add_index :operational_reasons, :operationable_id
  end

  def down
  	drop_table :operational_regions
    remove_index :operational_reasons, :operationable_type
    remove_index :operational_reasons, :operationable_id
  end
end
