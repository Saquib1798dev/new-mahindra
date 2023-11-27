class AddIndexToPincodeState < ActiveRecord::Migration
  def self.up
    add_index :pin_codes, :state
    add_index :cities, :name
  end

  def self.down
    remove_index :pin_codes, :state
    remove_index :cities, :name
  end
end
