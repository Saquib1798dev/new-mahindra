class AddContractIdInTransportOrderAndRatingRuleInChargeLineItems < ActiveRecord::Migration
  def self.up
    add_column :transport_orders,  :contract_id, :integer
    add_column :charge_line_items, :rating_rule_id, :integer
    TransportOrder.transaction do
      TransportOrder.all.each do |t|
        if t.rating_rule.present?
          t.update_attributes!(:contract_id => t.rating_rule.contract_id)
          line_item = t.charge_line_items.find_by_description(TransportOrder::FREIGHT_CHARGE[:description])
          line_item.update_attribute(:rating_rule_id, t.rating_rule_id) if line_item.present?
        end
      end
    end
  end

  def self.down
    remove_column :charge_line_items, :rating_rule_id
    remove_column :transport_orders, :contract_id
  end
end
