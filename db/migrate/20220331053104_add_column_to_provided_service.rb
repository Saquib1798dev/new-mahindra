class AddColumnToProvidedService < ActiveRecord::Migration
  def up
    unless column_exists?(:provided_services, :service_for)
      add_column :provided_services, :service_for, :string, :limit => 10, default: "Both"
    end
  end

  def down
    if column_exists?(:provided_services, :service_for)
      remove_column :provided_services, :service_for
    end
  end
end
