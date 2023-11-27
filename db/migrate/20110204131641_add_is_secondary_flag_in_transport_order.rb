class AddIsSecondaryFlagInTransportOrder < ActiveRecord::Migration
  def self.up
    add_column :transport_orders, :is_secondary, :boolean, :default => false
    add_column :responses,        :is_response_for_self_request, :boolean, :default => false

=begin
    # doesn't work
    Lr.remove_xapian_and_audit_callbacks
    Challan.remove_xapian_and_audit_callbacks
    TransportOrder.remove_xapian_and_audit_callbacks
=end
    Response.remove_xapian_and_audit_callbacks

    TransportOrder.transaction do
      Lr.find(:all, :include => [:quote]).each do |transport_order|
        if transport_order.quote.present? && transport_order.quote.procurement_request?
          if transport_order.delivered? && transport_order.delivered_to_contact_name.blank?
            transport_order.update_attributes!(:is_secondary => true, :delivered_to_contact_name => 'Customer')
          else
            transport_order.update_attributes!(:is_secondary => true)
          end
        end
      end

      Challan.find(:all).each do |transport_order|
        transport_order.update_attributes!(:is_secondary => true)
      end
    end

    Response.transaction do
      QuoteServiceProviderResponse.find(:all, :include => [:request]).each do |response|
        if response.service_provider_id == response.request.requester_id
          response.update_attributes!(:is_response_for_self_request => true)
        end
      end
    end
  end

  def self.down
    remove_column :transport_orders, :is_secondary
    remove_column :responses,        :is_response_for_self_request
  end
end
