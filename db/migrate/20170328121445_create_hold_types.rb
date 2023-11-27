class CreateHoldTypes < ActiveRecord::Migration
  def change
    create_table :hold_types do |t|
      t.string :hold_type
      t.string :description
      t.string :entity_type
      t.string :logic_type
      t.userstamps
      t.timestamps
    end
  end
end
