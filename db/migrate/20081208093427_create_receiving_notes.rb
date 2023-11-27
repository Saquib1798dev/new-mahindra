class CreateReceivingNotes < ActiveRecord::Migration
  def self.up
    create_table :receiving_notes do |t|
      t.integer :user_id
      t.string :driver_name
      t.string :vehicle_number
      t.datetime :arrival_at
      t.integer :pod_id
      t.boolean :is_damaged
      t.boolean :is_shortage
      t.integer :lr_id

      t.timestamps
    end
  end

  def self.down
    drop_table :receiving_notes
  end
end
