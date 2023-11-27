class ChangeWeightAndChargePrecision < ActiveRecord::Migration
  def self.up
    change_column :charge_line_items, :applicable_tax_rate, :decimal, :precision => 12, :scale => 3
    change_column :charge_line_items, :units, :decimal, :precision => 12, :scale => 3
    change_column :charge_line_items, :total_charge, :decimal, :precision => 12, :scale => 3
    change_column :charge_line_items, :unit_charge, :decimal, :precision => 12, :scale => 3
    change_column :charge_line_items, :estimated_units, :decimal, :precision => 12, :scale => 3
    change_column :consignment_contents, :units, :decimal, :precision => 12, :scale => 3
    change_column :consignment_contents, :dimensional_weight, :decimal, :precision => 12, :scale => 3
    change_column :contracts, :gc_or_lr_charge, :decimal, :precision => 12, :scale => 3
    change_column :contracts, :weight_per_cft, :decimal, :precision => 12, :scale => 3
    change_column :contracts, :cost_plus_percentage, :decimal, :precision => 12, :scale => 3
    change_column :coordinate_pairs, :map_distance, :decimal, :precision => 12, :scale => 3
    change_column :inventories, :quantity, :decimal, :precision => 12, :scale => 3
    change_column :inventory_audits, :quantity_before, :decimal, :precision => 12, :scale => 3
    change_column :inventory_audits, :quantity_after, :decimal, :precision => 12, :scale => 3
    change_column :inventory_audits, :tran_quantity, :decimal, :precision => 12, :scale => 3
    change_column :invoice_charge_line_items, :additional_charge, :decimal, :precision => 12, :scale => 3
    change_column :invoice_charge_line_items, :tax_amount, :decimal, :precision => 12, :scale => 3
    change_column :invoice_minimum_charges, :fixed_charge, :decimal, :precision => 12, :scale => 3
    change_column :invoice_minimum_charges, :minimum_charge, :decimal, :precision => 12, :scale => 3
    change_column :invoices, :total_charge, :decimal, :precision => 12, :scale => 3
    change_column :lr_contents, :units, :decimal, :precision => 12, :scale => 3
    change_column :lr_contents, :units_delivered, :decimal, :precision => 12, :scale => 3
    change_column :lr_contents, :units_damaged, :decimal, :precision => 12, :scale => 3
    change_column :lr_contents, :units_short, :decimal, :precision => 12, :scale => 3
    change_column :lr_pick_details, :units, :decimal, :precision => 12, :scale => 3
    change_column :products, :unit_weight, :decimal, :precision => 12, :scale => 3
    change_column :provided_services, :min_units, :decimal, :precision => 12, :scale => 3
    change_column :provided_services, :max_units, :decimal, :precision => 12, :scale => 3
    change_column :rating_rules, :min_charges, :decimal, :precision => 12, :scale => 3
    change_column :rating_rules, :fixed_charges_per_unit, :decimal, :precision => 12, :scale => 3
    change_column :rating_rules, :forward_transportation_charges_per_unit, :decimal, :precision => 12, :scale => 3
    change_column :rating_rules, :lower_unit_limit, :decimal, :precision => 12, :scale => 3
    change_column :rating_rules, :higher_unit_limit, :decimal, :precision => 12, :scale => 3
    change_column :rating_rules, :detention_charges, :decimal, :precision => 12, :scale => 3
    change_column :requests, :volumetric_weight, :decimal, :precision => 12, :scale => 3
    change_column :requests, :weight, :decimal, :precision => 12, :scale => 3
    change_column :responses, :total, :decimal, :precision => 12, :scale => 3
    change_column :responses, :fohv_percentage, :decimal, :precision => 12, :scale => 3
    change_column :services, :min_weight, :decimal, :precision => 12, :scale => 3
    change_column :services, :max_weight, :decimal, :precision => 12, :scale => 3
    change_column :targets, :tonnage, :decimal, :precision => 12, :scale => 3
    change_column :targets, :revenue, :decimal, :precision => 12, :scale => 3
    change_column :transport_orders, :weight, :decimal, :precision => 12, :scale => 3
    change_column :transport_orders, :base_charge, :decimal, :precision => 12, :scale => 3
    change_column :transport_orders, :gc_or_lr_charge, :decimal, :precision => 12, :scale => 3
    change_column :transport_orders, :service_charge, :decimal, :precision => 12, :scale => 3
    change_column :transport_orders, :total_charge, :decimal, :precision => 12, :scale => 3
    change_column :transport_orders, :distance, :decimal, :precision => 12, :scale => 3
    change_column :transport_orders, :volume, :decimal, :precision => 12, :scale => 3
    change_column :transport_orders, :weight_per_cft, :decimal, :precision => 12, :scale => 3
    change_column :truck_categories, :max_weight, :decimal, :precision => 12, :scale => 3
    change_column :truck_categories, :pct_weight_tolerance, :decimal, :precision => 12, :scale => 3
    change_column :truck_categories, :max_volume, :decimal, :precision => 12, :scale => 3
    change_column :truck_categories, :pct_volume_tolerance, :decimal, :precision => 12, :scale => 3
    change_column :truck_categories, :max_length, :decimal, :precision => 12, :scale => 3
    change_column :truck_categories, :max_width, :decimal, :precision => 12, :scale => 3
    change_column :truck_categories, :max_height, :decimal, :precision => 12, :scale => 3
    change_column :vehicle_weight_records, :gross_weight, :decimal, :precision => 12, :scale => 3
    change_column :vehicle_weight_records, :tare_weight, :decimal, :precision => 12, :scale => 3
  end

  def self.down
    change_column :charge_line_items, :applicable_tax_rate, :float
    change_column :charge_line_items, :units, :float
    change_column :charge_line_items, :total_charge, :float
    change_column :charge_line_items, :unit_charge, :float
    change_column :charge_line_items, :estimated_units, :float
    change_column :consignment_contents, :units, :float
    change_column :consignment_contents, :dimensional_weight, :float
    change_column :contracts, :gc_or_lr_charge, :float
    change_column :contracts, :weight_per_cft, :float
    change_column :contracts, :cost_plus_percentage, :float
    change_column :coordinate_pairs, :map_distance, :float
    change_column :inventories, :quantity, :float
    change_column :inventory_audits, :quantity_before, :float
    change_column :inventory_audits, :quantity_after, :float
    change_column :inventory_audits, :tran_quantity, :float
    change_column :invoice_charge_line_items, :additional_charge, :float
    change_column :invoice_charge_line_items, :tax_amount, :float
    change_column :invoice_minimum_charges, :fixed_charge, :float
    change_column :invoice_minimum_charges, :minimum_charge, :float
    change_column :invoices, :total_charge, :float
    change_column :lr_contents, :units, :float
    change_column :lr_contents, :units_delivered, :float
    change_column :lr_contents, :units_damaged, :float
    change_column :lr_contents, :units_short, :float
    change_column :lr_pick_details, :units, :float
    change_column :products, :unit_weight, :float
    change_column :provided_services, :min_units, :float
    change_column :provided_services, :max_units, :float
    change_column :rating_rules, :min_charges, :float
    change_column :rating_rules, :fixed_charges_per_unit, :float
    change_column :rating_rules, :forward_transportation_charges_per_unit, :float
    change_column :rating_rules, :lower_unit_limit, :float
    change_column :rating_rules, :higher_unit_limit, :float
    change_column :rating_rules, :detention_charges, :float
    change_column :requests, :volumetric_weight, :float
    change_column :requests, :weight, :float
    change_column :responses, :total, :float
    change_column :responses, :fohv_percentage, :float
    change_column :services, :min_weight, :float
    change_column :services, :max_weight, :float
    change_column :targets, :tonnage, :float
    change_column :targets, :revenue, :float
    change_column :transport_orders, :weight, :float
    change_column :transport_orders, :base_charge, :float
    change_column :transport_orders, :gc_or_lr_charge, :float
    change_column :transport_orders, :service_charge, :float
    change_column :transport_orders, :total_charge, :float
    change_column :transport_orders, :distance, :float
    change_column :transport_orders, :volume, :float
    change_column :transport_orders, :weight_per_cft, :float
    change_column :truck_categories, :max_weight, :float
    change_column :truck_categories, :pct_weight_tolerance, :float
    change_column :truck_categories, :max_volume, :float
    change_column :truck_categories, :pct_volume_tolerance, :float
    change_column :truck_categories, :max_length, :float
    change_column :truck_categories, :max_width, :float
    change_column :truck_categories, :max_height, :float
    change_column :vehicle_weight_records, :gross_weight, :float
    change_column :vehicle_weight_records, :tare_weight, :float
  end
end
