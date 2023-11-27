class AddIsServiceTaxIncludedToResponse < ActiveRecord::Migration
  def self.up
    add_column :quote_service_provider_responses, :is_service_tax_included, :boolean, :default => false
    add_column :quote_tt_responses, :is_service_tax_included, :boolean, :default => false
  end

  def self.down
    remove_column :quote_service_provider_responses, :is_service_tax_included
    remove_column :quote_tt_responses, :is_service_tax_included
  end
end
