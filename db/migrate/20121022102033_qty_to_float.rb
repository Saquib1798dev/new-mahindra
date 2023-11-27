class QtyToFloat < ActiveRecord::Migration
  def self.up
    change_column   :consignment_contents, :units,            :float

    change_column   :lr_contents,          :units,            :float
    change_column   :lr_contents,          :units_delivered,  :float
    change_column   :lr_contents,          :units_damaged,    :float
    change_column   :lr_contents,          :units_short,      :float
    change_column   :lr_pick_details,      :units,            :float

    change_column   :inventories,          :quantity,         :float
    change_column   :inventory_audits,     :quantity_before,  :float
    change_column   :inventory_audits,     :quantity_after,   :float
    change_column   :inventory_audits,     :tran_quantity,    :float
  end

  def self.down
    change_column   :consignment_contents, :units,            :integer

    change_column   :lr_contents,          :units,            :integer
    change_column   :lr_contents,          :units_delivered,  :integer
    change_column   :lr_contents,          :units_damaged,    :integer
    change_column   :lr_contents,          :units_short,      :integer
    change_column   :lr_pick_details,      :units,            :integer

    change_column   :inventories,          :quantity,         :integer
    change_column   :inventory_audits,     :quantity_before,  :integer
    change_column   :inventory_audits,     :quantity_after,   :integer
    change_column   :inventory_audits,     :tran_quantity,    :integer
  end
end
