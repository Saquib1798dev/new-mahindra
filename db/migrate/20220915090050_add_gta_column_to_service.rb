class AddGtaColumnToService < ActiveRecord::Migration
  def up
    add_column :services, :is_gta, :boolean unless column_exists?(:services, :is_gta)
  end

  def down
    remove_column :services, :is_gta unless column_exists?(:services, :is_gta)
  end
end
