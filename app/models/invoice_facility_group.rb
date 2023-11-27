class InvoiceFacilityGroup < ActiveRecord::Base
  belongs_to :company_relationship

  validates_presence_of :name

  serialize :service_provider_facility_list, Array
  serialize :shipper_facility_list, Array

  def facilities
    service_provider_facility_list.map { |id| Facility.find_by_id(id) }.compact
  end

  def locations
    shipper_facility_list.map { |id| Facility.find_by_id(id) }.compact
  end

  def self.fetch(service_provider, shipper, service_provider_branch_id, shipper_location_id)
    cr = service_provider.customer_relationships.find_by_customer_id(shipper.id) || service_provider.vendor_relationships.find_by_vendor_id(shipper.id)
    groups = cr.present? ? InvoiceFacilityGroup.where(company_relationship_id: cr.id) : []
    matching_group = groups.detect { |group| group.shipper_facility_list.include?(shipper_location_id.to_s) &&
                                             group.service_provider_facility_list.include?(service_provider_branch_id.to_s) }.presence ||
      groups.detect { |group| group.shipper_facility_list.include?(shipper_location_id.to_s) }.presence ||
      groups.detect { |group| group.service_provider_facility_list.include?(service_provider_branch_id.to_s) }.presence ||
      groups.detect { |group| group.service_provider_facility_list.blank? && group.shipper_facility_list.blank? }
    matching_group.present? ? matching_group.name : ""
  end
end

# == Schema Information
#
# Table name: invoice_facility_groups
#
#  id                             :integer          not null, primary key
#  company_relationship_id        :integer
#  name                           :string(255)      default("")
#  service_provider_facility_list :string(255)      default("--- []\n")
#  shipper_facility_list          :string(255)      default("--- []\n")
#  created_at                     :datetime
#  updated_at                     :datetime
#
# Indexes
#
#  idx_invoice_facility_groups_1  (company_relationship_id)
#
