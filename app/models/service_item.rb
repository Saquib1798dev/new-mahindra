class ServiceItem < ActiveRecord::Base
  belongs_to        :provided_service
  belongs_to        :service_provider, class_name: 'Company'
  belongs_to        :service_item_category, class_name: 'CategoryCode'
  #validates_presence_of     :name
  validate          :check_if_name_exists

  def self.service_item_categories(company=nil)
    CategoryCode.code_objects_for("ServiceItem",company).map(&:name).compact
  end

  def allow_float_for_unit_type
  	cc = CategoryCode.find_by_category_and_name("SupplementaryServiceUnitType", unit_type) if unit_type.present?
    cc.present? && cc.is_float_type?
  end
  def check_if_name_exists
    errors.add(:base, "Code cannot be blank!") if name.blank?
  end

end

# == Schema Information
#
# Table name: service_items
#
#  id                  :integer          not null, primary key
#  name                :string(50)
#  display_name        :string(50)
#  description         :string(255)
#  unit_type           :string(20)
#  company_id          :integer
#  active              :boolean
#  creator_id          :integer
#  updater_id          :integer
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  provided_service_id :integer
#
# Indexes
#
#  index_service_items_on_company_id  (company_id)
#
