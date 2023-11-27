class ColumnLengthParity < ActiveRecord::Migration
  def self.up
    change_column :coordinates, :address_line1, :string, :limit => 255
    change_column :coordinates, :address_line2, :string, :limit => 255
    change_column :coordinates, :address_line3, :string, :limit => 255

    change_column :coordinates, :city, :string, :limit => 50
    change_column :pin_codes,   :city, :string, :limit => 50
    change_column :cities,      :name, :string, :limit => 50

    change_column :cities,                  :state,              :string, :limit => 50
    change_column :coordinates,             :state,              :string, :limit => 50
    change_column :facilities,              :state,              :string, :limit => 50
    change_column :lane_addnl_attrs,        :state,              :string, :limit => 50
    change_column :pin_codes,               :state,              :string, :limit => 50
    change_column :transport_orders,        :consignor_state,    :string, :limit => 50
    change_column :transport_orders,        :consignee_state,    :string, :limit => 50
    change_column :vehicle_availabilities,  :available_at_state, :string, :limit => 50
    change_column :states,                  :name,               :string, :limit => 50
  end

  def self.down
    change_column :coordinates, :address_line1, :string, :limit => 60
    change_column :coordinates, :address_line2, :string, :limit => 60
    change_column :coordinates, :address_line3, :string, :limit => 60

    change_column :coordinates, :city, :string, :limit => 20
    change_column :pin_codes,   :city, :string, :limit => 20
    change_column :cities,      :name, :string, :limit => 255

    change_column :cities,                  :state,              :string, :limit => 255
    change_column :coordinates,             :state,              :string, :limit => 20
    change_column :facilities,              :state,              :string, :limit => 20
    change_column :lane_addnl_attrs,        :state,              :string, :limit => 35
    change_column :pin_codes,               :state,              :string, :limit => 35
    change_column :transport_orders,        :consignor_state,    :string, :limit => 30
    change_column :transport_orders,        :consignee_state,    :string, :limit => 30
    change_column :vehicle_availabilities,  :available_at_state, :string, :limit => 20
    change_column :states,                  :name,               :string, :limit => 255
  end
end
