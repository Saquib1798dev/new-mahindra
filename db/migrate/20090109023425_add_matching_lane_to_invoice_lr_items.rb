class AddMatchingLaneToInvoiceLrItems < ActiveRecord::Migration
  def self.up
    add_column :invoice_lr_items, :matching_lane_id, :integer
  end

  def self.down
    add_column :invoice_lr_items, :matching_lane_id
  end
end
