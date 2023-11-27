class ChangeTotal2FromIntegerToFloat < ActiveRecord::Migration
  def self.up
    change_column :quote_service_provider_responses, :total2, :float
    change_column :quote_tt_responses, :total2, :float
  end

  def self.down
    change_column :quote_service_provider_responses, :total2, :integer
    change_column :quote_tt_responses, :total2, :integer
  end
end
