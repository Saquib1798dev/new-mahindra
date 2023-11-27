class ChangeConsignmentValueOnTransportOrder < ActiveRecord::Migration
  def up
    Company
    Lr.where("trim(coalesce(consignment_value, '')) = ''").update_all(consignment_value: 0)
    change_column :transport_orders, :consignment_value, :decimal, precision: 12, scale: 3
  end

  def down
    change_column :transport_orders, :consignment_value, :string, limit: 10
  end
end
