class ChangeAdditionalNotesTypeInResponseToText < ActiveRecord::Migration
  def self.up
    remove_column :quote_service_provider_responses, :additional_notes
    add_column :quote_service_provider_responses, :additional_notes, :text
  end

  def self.down
    remove_column :quote_service_provider_responses, :additional_notes
    add_column :quote_service_provider_responses, :additional_notes, :string
  end
end
