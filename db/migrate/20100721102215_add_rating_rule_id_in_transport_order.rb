class AddRatingRuleIdInTransportOrder < ActiveRecord::Migration
  def self.up
    add_column :transport_orders, :rating_rule_id, :integer
  end

  def self.down
    drop_column :transport_oders, :rating_rule_id
  end
end
