class AddTimeZoneToDelayedJob < ActiveRecord::Migration
  def up
    add_column :delayed_jobs, :shipx_time_zone, :string, :limit => 255 unless column_exists?(:delayed_jobs, :shipx_time_zone)
  end

  def down
    remove_column :delayed_jobs, :shipx_time_zone if column_exists?(:delayed_jobs, :shipx_time_zone)
  end

end
