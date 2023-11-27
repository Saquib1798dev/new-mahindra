class AddQuotesColumnToLrs < ActiveRecord::Migration
  def self.up
    add_column :lrs, :consignor_address_id, :integer
    add_column :lrs, :consignee_address_id, :integer
    add_column :lrs, :is_pickup_from_door, :boolean
    add_column :lrs, :is_drop_to_door, :boolean
    add_column :lrs, :weight, :float
    add_column :lrs, :weight_measure, :string
    add_column :lrs, :payment_mode, :string
    add_column :lrs, :truck_category_id, :integer
    add_column :lrs, :serving_facility_at_origin_id, :integer
    add_column :lrs, :serving_facility_at_destination_id, :integer
    add_column :lrs, :base_charge, :float
    add_column :lrs, :gc_or_lr_charge, :float
    add_column :lrs, :service_charge, :float
    add_column :lrs, :total_charge, :float
    add_column :lrs, :service_provider_id, :integer
    add_column :lrs, :distance, :float
  end

  def self.down
    remove_column :lrs, :consignor_address_id
    remove_column :lrs, :consignee_address_id
    remove_column :lrs, :is_pickup_from_door
    remove_column :lrs, :is_drop_to_door
    remove_column :lrs, :weight
    remove_column :lrs, :weight_measure
    remove_column :lrs, :payment_mode
    remove_column :lrs, :truck_category_id
    remove_column :lrs, :serving_facility_at_origin_id
    remove_column :lrs, :serving_facility_at_destination_id
    remove_column :lrs, :base_charge
    remove_column :lrs, :gc_or_lr_charge
    remove_column :lrs, :service_charge
    remove_column :lrs, :total_charge
    remove_column :lrs, :service_provider_id
    remove_column :lrs, :distance
  end
end
