class EnhanceVehicles < ActiveRecord::Migration
  def up
    add_column :vehicles, :manufacturer_name, :string
    add_column :vehicles, :manufactured_on, :string
    add_column :vehicles, :manufacturer_model, :string
    add_column :vehicles, :np_available, :boolean
    add_column :vehicles, :permit_expiring_at, :datetime
    add_column :vehicles, :fc_status, :string
    add_column :vehicles, :gps_unit_identifier, :string
    add_column :vehicles, :is_blacklisted, :boolean
    add_column :vehicles, :blacklist_reason_code, :string
    add_column :vehicles, :notes, :text
  end

  def down
    remove_column :vehicles, :manufacturer_name
    remove_column :vehicles, :manufactured_on
    remove_column :vehicles, :manufacturer_model
    remove_column :vehicles, :np_available
    remove_column :vehicles, :permit_expiring_at
    remove_column :vehicles, :fc_status
    remove_column :vehicles, :gps_unit_identifier
    remove_column :vehicles, :is_blacklisted
    remove_column :vehicles, :blacklist_reason_code
    remove_column :vehicles, :notes
  end
end
