class AddRequiredFieldConfigToFacilities < ActiveRecord::Migration
  def change
    add_column :facilities, :is_product_invoice_required_for_consignments, :boolean, default: false
    add_column :facilities, :is_consignment_value_required_for_consignments, :boolean, default: false
    add_column :facilities, :is_ref1_required_for_consignments, :boolean, default: false
    add_column :facilities, :is_ref2_required_for_consignments, :boolean, default: false
  end
end
