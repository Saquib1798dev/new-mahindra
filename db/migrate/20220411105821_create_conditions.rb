class CreateConditions < ActiveRecord::Migration
  def change
    create_table :conditions do |t|
      t.string :condition_name
      t.text :condition_attrs
      t.integer :shipx_customer_id
      t.integer :condition_implementation_id
      t.integer :creator_id
      t.integer :updater_id

      t.timestamps
    end
  end
end
