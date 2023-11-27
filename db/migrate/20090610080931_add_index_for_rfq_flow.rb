class AddIndexForRfqFlow < ActiveRecord::Migration
  def self.up
    add_index :quotes, [:shipper_id, :is_rfq]
    add_index :quotes, [:saved_by_id, :is_booked]
    add_index :quote_service_provider_responses, :quote_tt_response_id
    add_index :quote_service_provider_responses, :quote_id
    add_index :quote_tt_response_line_items, [:quote_tt_response_id, :description], :name => 'by_tt_response_and_description'
    add_index :quote_response_line_items, [:quote_service_provider_response_id, :description], :name => 'by_service_provider_response_and_description'

    add_index :users, :login
    add_index :users, :email
    add_index :users, :facility_id

    add_index :facilities, [:company_id, :city]
    add_index :facilities, :city

    add_index :airports, :city
    add_index :airports, :code

    add_index :companies, :type
    add_index :company_relations, :first_company_id

    add_index :consignment_contents, :quote_id

    add_index :received_messages, [:recipient_id, :state]
    add_index :sent_messages, :sender_id

    add_index :ratings, :service_provider_id
  end

  def self.down
    remove_index :quotes, [:shipper_id, :is_rfq]
    remove_index :quotes, [:saved_by_id, :is_booked]
    remove_index :quote_service_provider_responses, :quote_tt_response_id
    remove_index :quote_service_provider_responses, :quote_id
    remove_index :quote_tt_response_line_items, :name => 'by_tt_response_and_description'
    remove_index :quote_response_line_items, :name => 'by_service_provider_response_and_description'

    remove_index :users, :login
    remove_index :users, :email
    remove_index :users, :facility_id

    remove_index :facilities, [:company_id, :city]
    remove_index :facilities, :city

    remove_index :airports, :city
    remove_index :airports, :code

    remove_index :companies, :type
    remove_index :company_relations, :first_company_id

    remove_index :consignment_contents, :quote_id

    remove_index :received_messages, [:recipient_id, :state]
    remove_index :sent_messages, :sender_id

    remove_index :ratings, :service_provider_id
  end
end
