class AddIndexOnCodeAndNameInPincodes < ActiveRecord::Migration
  def self.up
    add_index :pin_codes, :code
    add_index :pin_codes, :name
  end

  def self.down
    remove_index :pin_codes, :code
    remove_index :pin_codes, :name
  end
end
