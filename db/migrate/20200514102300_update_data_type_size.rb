class UpdateDataTypeSize < ActiveRecord::Migration
  def up
    change_column :companies, :name, :string, :limit => 255
  end

  def down
    change_column :companies, :name, :string, :limit => 60
  end
end
