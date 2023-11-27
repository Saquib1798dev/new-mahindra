class AddIndexOnCodeNameCombinationInPinCodes < ActiveRecord::Migration
  def self.up
    add_index :pin_codes, [:code, :name]
  end

  def self.down
    remove_index :pin_codes, [:code, :name]
  end
end
