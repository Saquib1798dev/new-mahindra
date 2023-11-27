class CreateHolds < ActiveRecord::Migration
  def change
    create_table :holds do |t|
      t.integer :hold_type_id
      t.integer :entityable_id
      t.string  :entityable_type
      t.string :remarks
      t.integer :reason_code_id
      t.userstamps
      t.timestamps
    end
  end
end
