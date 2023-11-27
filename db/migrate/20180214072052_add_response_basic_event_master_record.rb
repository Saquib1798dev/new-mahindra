class AddResponseBasicEventMasterRecord < ActiveRecord::Migration
  def self.up
  	EventMasterRecord.create!(name: 'GENERAL', entity_type: 'QuoteServiceProviderResponse', sequence_number: 400, is_selectable_from_ui: true) unless EventMasterRecord.where(name: 'GENERAL').where(entity_type: 'QuoteServiceProviderResponse').present?
  	EventMasterRecord.create!(name: 'BOOKED', entity_type: 'QuoteServiceProviderResponse', sequence_number: 410, is_selectable_from_ui: true) unless EventMasterRecord.where(name: 'BOOKED').where(entity_type: 'QuoteServiceProviderResponse').present?
  	EventMasterRecord.create!(name: 'REJECTED', entity_type: 'QuoteServiceProviderResponse', sequence_number: 420, is_selectable_from_ui: true) unless EventMasterRecord.where(name: 'REJECTED').where(entity_type: 'QuoteServiceProviderResponse').present?
  	EventMasterRecord.create!(name: 'CANCELED', entity_type: 'QuoteServiceProviderResponse', sequence_number: 430, is_selectable_from_ui: true) unless EventMasterRecord.where(name: 'CANCELED').where(entity_type: 'QuoteServiceProviderResponse').present?
  end

  def self.down
  	EventMasterRecord.where(name: 'GENERAL').where(entity_type: 'QuoteServiceProviderResponse').map(&:destroy)
  	EventMasterRecord.where(name: 'BOOKED').where(entity_type: 'QuoteServiceProviderResponse').map(&:destroy)
  	EventMasterRecord.where(name: 'REJECTED').where(entity_type: 'QuoteServiceProviderResponse').map(&:destroy)
  	EventMasterRecord.where(name: 'CANCELED').where(entity_type: 'QuoteServiceProviderResponse').map(&:destroy)
  end
end
