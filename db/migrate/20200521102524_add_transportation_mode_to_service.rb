class AddTransportationModeToService < ActiveRecord::Migration
  def up
    add_column :services, :transportation_mode, :string unless column_exists?(:services, :transportation_mode)
  end

  def down
    remove_column :services, :transportation_mode if column_exists?(:services, :transportation_mode)
  end
end
