class CorrectConsignorCompanyNameForSecondaryTransportOrders < ActiveRecord::Migration
  def self.up
    transport_orders = TransportOrder.all.select { |x| x.consignor_address_id.present? &&
      x.is_secondary == true && x.consignor_address.try(:company).try(:name) != x.consignor_company_name }
    transport_orders.map do |transport_order|
      transport_order.update_attributes!(:consignor_company_name => transport_order.consignor_address.try(:company).try(:name))
    end
  end

  def self.down
  end
end
