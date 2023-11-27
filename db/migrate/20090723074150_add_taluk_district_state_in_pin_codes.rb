class AddTalukDistrictStateInPinCodes < ActiveRecord::Migration
  def self.up
    add_column :pin_codes, :taluk, :string, :limit => 50
    add_column :pin_codes, :district, :string, :limit => 50
    add_column :pin_codes, :state, :string, :limit => 35
  end

  def self.down
    drop_column :pincodes, :taluk
    drop_column :pincodes, :district
    drop_column :pincodes, :state
  end
end
