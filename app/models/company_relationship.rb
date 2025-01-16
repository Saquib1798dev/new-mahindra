class CompanyRelationship < ActiveRecord::Base
  include WithScopeConcern
  # stampable
  belongs_to      :vendor,             :class_name => 'Company', :foreign_key => :vendor_id
  belongs_to      :customer,           :class_name => 'Company', :foreign_key => :customer_id
  has_many        :performance_ratings 
  has_many        :invoice_facility_groups, dependent: :destroy

  acts_as_xapian  :texts =>  [:customer_name, :customer_code, :vendor_name, :vendor_code, :customer_id_to_s, :is_primary_customer, :vendor_id_to_s,
                              :customer_service_category_names, :vendor_service_category_names, :customer_facilities_name,
                              :customer_pan_number, :vendor_pan_number, :customer_gst_number, :vendor_gst_number],
                   :terms =>  [[:customer_id_to_s, "C", "customer"], [:vendor_id_to_s, "V", "vendor"]]
  attr_accessor   :primary_company_id_for_secondary_customer
  attr_accessor   :is_subscribed, :is_new_record

  after_create    :create_secondary_relationship_if_required

  def customer_name
    customer.try(:name)
  end

  def vendor_name
    vendor.try(:name)
  end

  def customer_code
    customer.try(:code)
  end

  def vendor_code
    vendor.try(:code)
  end

  def customer_id_to_s
    customer_id.to_s
  end

  def vendor_id_to_s
    vendor_id.to_s
  end

  def customer_service_category_names
    customer.try(:service_category_names)
  end

  def vendor_service_category_names
    vendor.try(:service_category_names)
  end

  [:customer, :vendor].each do |rel|
    [:pan_number, :gst_number].each do |prop|
      define_method ("#{rel}_#{prop.to_s}") {send(rel).respond_to?(prop) ? send(rel)&.send(prop) : nil }
    end
  end

#-- To search customers with facility code
  def customer_facilities_name
    customer.try(:facilities).to_a.map(&:code).join(" ")
  end

  def aggregated_performance_rating
    if @aggregated_performance_rating.blank?
      percentages = performance_ratings.map { |p| p.percentage }
      valid_percentages = percentages.select {|p| p.present? }
      if valid_percentages.present?
        v = valid_percentages.inject(0.0) { |sum, p| sum = sum + p }/valid_percentages.size
        @aggregated_performance_rating = v.round(2)
      end
    end
    @aggregated_performance_rating
  end

  def performance_star_rating
    r = aggregated_performance_rating
    r.present? ? (r/20.0).round(2) : nil
  end

  def self.relationship?(first_company_id, second_company_id)
    first_company_id == second_company_id ||
      CompanyRelationship.find_by_vendor_id_and_customer_id(first_company_id, second_company_id).present? ||
      CompanyRelationship.find_by_vendor_id_and_customer_id(second_company_id, first_company_id).present?
  end

  def self.primary_relationship?(first_company_id, second_company_id)
    first_company_id == second_company_id ||
      CompanyRelationship.find_by_vendor_id_and_customer_id_and_is_primary_customer(first_company_id, second_company_id, true).present? ||
      CompanyRelationship.find_by_vendor_id_and_customer_id_and_is_primary_customer(second_company_id, first_company_id, true).present?
  end

  private

  def create_secondary_relationship_if_required
    if self.is_primary_customer == false && self.primary_company_id_for_secondary_customer.present?
      CompanyRelationship.create(:customer_id => self.customer_id, :vendor_id => self.primary_company_id_for_secondary_customer)
    end
  end
end

# == Schema Information
#
# Table name: company_relationships
#
#  id                           :integer          not null, primary key
#  vendor_id                    :integer
#  customer_id                  :integer
#  is_primary_customer          :boolean          default(FALSE)
#  created_at                   :datetime
#  updated_at                   :datetime
#  creator_id                   :integer
#  updater_id                   :integer
#  is_vendor_an_intermediary    :boolean          default(FALSE)
#  track_inventory              :boolean
#  billing_cycle                :string(24)
#  always_bill_with_service_tax :boolean          default(FALSE)
#
# Indexes
#
#  index_company_relationships_on_customer_id  (customer_id)
#  index_company_relationships_on_vendor_id    (vendor_id)
#
