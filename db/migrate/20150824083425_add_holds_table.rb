class AddHoldsTable < ActiveRecord::Migration
  def up
    create_table "consignment_holds" do |t|
      t.string "hold_type"
      t.integer "lr_id"
    end
    remove_column "transport_orders", "hold_on_permits"
    remove_column "transport_orders", "hold_on_dacc"
    remove_column "transport_orders", "hold_on_discrepancy"
    remove_column "transport_orders", "hold_remarks_on_permits"
    remove_column "transport_orders", "hold_remarks_on_dacc"
    remove_column "transport_orders", "hold_remarks_on_discrepancy"
  end

  def down
  end
end
