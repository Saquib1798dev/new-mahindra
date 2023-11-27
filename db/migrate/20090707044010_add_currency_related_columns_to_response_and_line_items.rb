class AddCurrencyRelatedColumnsToResponseAndLineItems < ActiveRecord::Migration
  def self.up
    add_column :quote_service_provider_responses, :total_currency, :string, :limit => 20, :default => "INR"
    add_column :quote_service_provider_responses, :total2, :integer
    add_column :quote_service_provider_responses, :total2_currency, :string, :limit => 20
    add_column :quote_service_provider_responses, :is_response_in_two_currencies, :boolean
    add_column :quote_service_provider_responses, :additional_notes, :string

    add_column :quote_tt_responses, :total_currency, :string, :limit => 20, :default => "INR"
    add_column :quote_tt_responses, :total2, :integer
    add_column :quote_tt_responses, :total2_currency, :string, :limit => 20
    add_column :quote_tt_responses, :is_response_in_two_currencies, :boolean

    add_column :quote_service_provider_responses, :shipx_commission, :integer
    add_column :quote_service_provider_responses, :shipx_commission_in_currency2, :integer
  end

  def self.down
    remove_column :quote_service_provider_responses, :total_currency
    remove_column :quote_service_provider_responses, :total2
    remove_column :quote_service_provider_responses, :total2_currency
    remove_column :quote_service_provider_responses, :is_response_in_two_currencies
    remove_column :quote_service_provider_responses, :additional_notes

    remove_column :quote_tt_responses, :total_currency
    remove_column :quote_tt_responses, :total2
    remove_column :quote_tt_responses, :total2_currency
    remove_column :quote_tt_responses, :is_response_in_two_currencies

    remove_column :quote_service_provider_responses, :shipx_commission
    remove_column :quote_service_provider_responses, :shipx_commission_in_currency2
  end
end
