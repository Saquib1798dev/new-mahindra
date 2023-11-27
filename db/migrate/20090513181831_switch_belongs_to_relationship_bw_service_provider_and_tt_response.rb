class SwitchBelongsToRelationshipBwServiceProviderAndTtResponse < ActiveRecord::Migration
  def self.up
    add_column    :quote_service_provider_responses, :quote_tt_response_id, :integer
    remove_column :quote_tt_responses, :quote_service_provider_response_id
  end

  def self.down
    add_column    :quote_tt_responses, :quote_service_provider_response_id, :integer
    remove_column :quote_service_provider_responses, :quote_tt_response_id
  end
end
