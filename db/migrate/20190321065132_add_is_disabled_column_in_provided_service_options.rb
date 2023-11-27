class AddIsDisabledColumnInProvidedServiceOptions < ActiveRecord::Migration
  def up
    add_column :provided_service_options, :is_disabled, :boolean, default: false unless column_exists?(:provided_service_options, :is_disabled)
  end

  def down
    remove_column :provided_service_options, :is_disabled if column_exists?(:provided_service_options, :is_disabled)
  end
end
