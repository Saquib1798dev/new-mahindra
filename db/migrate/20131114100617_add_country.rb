class AddCountry < ActiveRecord::Migration
  def self.up
    add_column    :states, :country_code, :string, :limit => 2
    add_column    :cities, :country_code, :string, :limit => 2
    add_column    :pin_codes, :country_code, :string, :limit => 2
    add_column    :coordinates, :country_code, :string, :limit => 2
    add_column    :documentations, :country_code, :string, :limit => 2
    add_column    :facilities, :country_code, :string, :limit => 2
    add_column    :lane_addnl_attrs, :country_code, :string, :limit => 2
    add_column    :requests, :destination_country_code, :string, :limit => 2
    add_column    :requests, :origin_country_code, :string, :limit => 2
    add_column    :transport_orders, :consignee_country_code, :string, :limit => 2
    add_column    :transport_orders, :consigonor_country_code, :string, :limit => 2
    add_column    :vehicle_availabilities, :country_code, :string, :limit => 2

    State.update_all(:country_code => 'IN')
    City.update_all(:country_code => 'IN')
    PinCode.update_all(:country_code => 'IN')
  end

  def self.down
    remove_column    :states, :country_code
    remove_column    :cities, :country_code
    remove_column    :pin_codes, :country_code
    remove_column    :coordinates, :country_code
    remove_column    :documentations, :country_code
    remove_column    :facilities, :country_code
    remove_column    :lane_addnl_attrs, :country_code
    remove_column    :requests, :destination_country_code
    remove_column    :requests, :origin_country_code
    remove_column    :transport_orders, :consignee_country_code
    remove_column    :transport_orders, :consigonor_country_code
    remove_column    :vehicle_availabilities, :country_code
  end
end
