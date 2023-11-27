class AdditionalRefConfig < ActiveRecord::Base
  serialize :additional_attributes, Hash

  SUPPORTED_ENTITIES = ['Lr','Invoice','DepsIncident','Quote','ConsignmentInvoice','ReconcileDetail', 'CategoryCode', 'Company', 'LrContent', 'Contract', 'Vehicle'].sort
  SUPPORTED_TYPE_TEXT = 'Text'
  SUPPORTED_TYPE_SELECT = 'Select'
  SUPPORTED_TYPE_DATE = 'Date'
  SUPPORTED_TYPE_NUMERIC = 'Numeric'
  SUPPORTED_TYPE_TAGS    = 'Tags'
  SUPPORTED_TYPE = [SUPPORTED_TYPE_TEXT, SUPPORTED_TYPE_SELECT, SUPPORTED_TYPE_DATE, SUPPORTED_TYPE_NUMERIC, SUPPORTED_TYPE_TAGS]
  FIELD_REF_TYPE = "ref_type"
  FEILD_SELECT_REF_CAT_CODE = "select_ref_category_code"
  FIELD_FILTERS = "filters"
  FIELD_OPER = "oper"
  FIELD_KEY = "key"
  FIELD_VALUE = "value"

  belongs_to :company
  belongs_to :managed_by_company, class_name: "Company", foreign_key: :shipx_customer_id

  before_validation :remove_empty_filters

  validates_presence_of :name
  validate :validate_additional_ref_config_name
  validates :name, uniqueness: { scope: :company_id, message: "should be unique for a company" }

  def self.additional_ref_configs_for_company_and_entity(company_id, entity_name)
    self.where(company_id: company_id, entity: entity_name)
  end

  def self.filters
    Rails.application.config.additional_ref_config.filters
  end

  def self.filter_for(entity)
    filters[entity]
  end

  def ui_group_name
    return "Others" unless  ui_group_category_code_id.present?
    CategoryCode.find_by_id(ui_group_category_code_id)&.name || "Others"
  end

  private

  def remove_empty_filters
    return unless additional_attributes[FIELD_FILTERS].present?
    additional_attributes[FIELD_FILTERS].delete_if{|f| f[FIELD_KEY].blank? || f[FIELD_VALUE].blank?}
    additional_attributes.delete(FIELD_FILTERS) unless additional_attributes[FIELD_FILTERS].present?
  end

  def validate_additional_ref_config_name
    if name.present?
      errors.add(:base, "Name should start with letter or underscore") if name[0].match(/[^a-zA-Z\_]/).present?
      errors.add(:base, "Name cannot start with XML") if name[0..2].to_s&.downcase == "xml"
      errors.add(:base, "Name should contain only letters, digits, underscore, hyphens and periods") if name.match(/[^\w\-\.]/).present?
      errors.add(:base, "Name should be unique for a company") if AdditionalRefConfig.where(name: [name, name.to_s.dasherize, name.to_s.underscore], company_id: company_id, shipx_customer_id: shipx_customer_id).present? && changes.keys.include?("name")
    end
  end

end

# == Schema Information
#
# Table name: additional_ref_configs
#
#  id                        :integer          not null, primary key
#  name                      :string(50)
#  entity                    :string(50)
#  additional_attributes     :text
#  company_id                :integer
#  shipx_customer_id         :integer
#  creator_id                :integer
#  updater_id                :integer
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  ui_group_category_code_id :integer
#
# Indexes
#
#  index_additional_ref_configs_on_company_id_and_entity  (company_id,entity)
#  index_additional_ref_configs_on_shipx_customer_id      (shipx_customer_id)
#
