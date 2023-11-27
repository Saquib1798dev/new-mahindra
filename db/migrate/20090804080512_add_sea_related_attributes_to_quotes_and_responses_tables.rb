class AddSeaRelatedAttributesToQuotesAndResponsesTables < ActiveRecord::Migration
  def self.up
    add_column :quote_service_provider_responses, :unit_for_rate_calculation, :string, :limit => 10
    add_column :quote_response_line_items, :unit_measure, :string, :limit => 10
    add_column :quote_tt_response_line_items, :unit_measure, :string, :limit => 10
  end

  def self.down
    remove_column :quote_service_provider_responses, :unit_for_rate_calculation
    remove_column :quote_response_line_items, :unit_measure
    remove_column :quote_tt_response_line_items, :unit_measure
  end
end
