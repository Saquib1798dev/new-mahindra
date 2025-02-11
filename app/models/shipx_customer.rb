class ShipxCustomer < ActiveRecord::Base
  # stampable

  belongs_to            :company
  validates_presence_of :company_id
  after_save            :clear_shipx_customer_cache_for_company
  after_destroy         :clear_shipx_customer_cache_for_company

  def self.shipx_customer?(c_id)
	  c_id.present? && find_by_company_id(c_id).present?
  end

  def self.shipx_customers
    self.all.map(&:company)
  end

  def self.company_ids
    @company_ids ||= pluck(:company_id)
  end

  private
  def clear_shipx_customer_cache_for_company
    company&.shipx_customer_clear_cache
  end

end

# == Schema Information
#
# Table name: shipx_customers
#
#  id         :integer          not null, primary key
#  company_id :integer
#  creator_id :integer
#  updater_id :integer
#  created_at :datetime
#  updated_at :datetime
#
# Indexes
#
#  index_shipx_customers_on_company_id  (company_id)
#
