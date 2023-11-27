class AddUnitTypeInLrContents < ActiveRecord::Migration
  def self.up
    add_column :lr_contents, :unit_type, :string, :limit => 20
  end

  def self.down
    remove_column :lr_contents, :unit_type
  end
end
