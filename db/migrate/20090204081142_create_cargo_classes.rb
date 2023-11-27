class CreateCargoClasses < ActiveRecord::Migration
  def self.up
    create_table :cargo_classes do |t|
      t.string :description

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :cargo_classes
  end
end
