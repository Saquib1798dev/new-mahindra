class AddTimeZoneToCompany < ActiveRecord::Migration
  def up
    add_column :companies, :time_zone, :string, :limit => 255 unless column_exists?(:companies, :time_zone)
  end

  def down
    remove_column :companies, :time_zone if column_exists?(:companies, :time_zone)
  end
end
