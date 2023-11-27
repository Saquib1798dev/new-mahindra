class RemoveUnusedTtAndAirRelatedTables < ActiveRecord::Migration
  def self.up
    drop_table :airports
    drop_table :airlines
    drop_table :countries
    drop_table :regions
    drop_table :airline_rate_additional_charges
    drop_table :airline_rate_publications
    drop_table :airline_rates
    drop_table :airline_rate_weight_categories
    drop_table :service_provider_air_additional_charge_contracts
    drop_table :service_provider_air_additional_charges
    drop_table :service_provider_air_contracts
    drop_table :service_provider_air_pickup_drop_charges
    drop_table :service_provider_air_pickup_drop_charge_weight_categories
    drop_table :shipper_offline_discounts
    drop_table :shipper_charge_categories
    drop_table :shipper_service_subscriptions
    drop_table :service_provider_brokerages
    drop_table :tt_invoice_line_items
    drop_table :tt_invoice_payments
    drop_table :tt_invoices
    drop_table :quote_tt_responses
    drop_table :quote_tt_response_line_items
  end

  def self.down
  end
end
