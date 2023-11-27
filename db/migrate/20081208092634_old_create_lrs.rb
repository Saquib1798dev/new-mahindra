class OldCreateLrs < ActiveRecord::Migration
  def self.up
    create_table :lrs do |t|
      t.string :number
      t.boolean :is_full_load
      t.string :risk
      t.text :notes

      t.timestamps
    end
  end

  def self.down
    drop_table :lrs
  end
end
