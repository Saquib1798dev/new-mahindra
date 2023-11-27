class AddBookingInsuranceOptionNoToQuotesAndAssociatedTables < ActiveRecord::Migration
  def self.up
    add_column :quotes, :is_booked, :boolean, :default => false
    add_column :quotes, :is_insurance_required, :boolean, :default => false
    add_column :quote_service_provider_responses, :option_number, :integer
    add_column :quote_tt_responses, :option_number, :integer
  end

  def self.down
    remove_column :quotes, :is_booked
    remove_column :quotes, :is_insurance_required
    remove_column :quote_service_provider_responses, :option_number
    remove_column :quote_tt_responses, :option_number
  end
end
