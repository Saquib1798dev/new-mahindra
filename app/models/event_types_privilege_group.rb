class EventTypesPrivilegeGroup < ActiveRecord::Base
  belongs_to :privilege_group
  belongs_to :event_master_record
  audited    :associated_with => :privilege_group, allow_mass_assignment: true, except: [:creator_id, :updater_id]

  delegate :name, :entity_type, :to => :event_master_record

  #current_company = self.first.privilege_group.company unless self.first.blank?
  ENTITY_TYPE_SUBSCRIPTION_HASH = {"Quote" => "view_pickup_requests", "Lr" => "view_consignments", "Manifest" => "manage_manifests", 
  																 "Challan" => "manage_procurements", "ProposalRequest" => "manage_rfp", "Vehicle" => "manage_vehicles",
  																 "QuoteServiceProviderResponse" => "view_pickup_requests", "VehicleOrder" => "manage_procurements", "Payment" => "record_payments",
                                   "Invoice" =>"view_customer_invoices", "FileUpload" => "" }

  def self.has_privilege?(company, entity_type)
  	ENTITY_TYPE_SUBSCRIPTION_HASH[entity_type].present? && company.present? &&
  		company.has_company_privilege?(ENTITY_TYPE_SUBSCRIPTION_HASH[entity_type])
  end
end

# == Schema Information
#
# Table name: event_types_privilege_groups
#
#  id                     :integer          not null, primary key
#  privilege_group_id     :integer
#  can_create             :boolean
#  event_master_record_id :integer
#  created_at             :datetime
#  updated_at             :datetime
#
# Indexes
#
#  idx_event_types_privilege_groups_on_group_event_master  (privilege_group_id,event_master_record_id)
#
