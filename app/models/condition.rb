class Condition < ActiveRecord::Base
  serialize :condition_attrs, Hash
  belongs_to :company, class_name: "Company", foreign_key: :shipx_customer_id
  validates_presence_of :condition_name
  validates_presence_of :condition_attrs
  validates_presence_of :condition_implementation_id
  validates :condition_name, uniqueness: { scope: :shipx_customer_id, message: "should be unique for a company" }
  validate  :validate_class_name_and_method_name
  belongs_to :condition_implementation, class_name: "CategoryCode", foreign_key: :condition_implementation_id


  def validate_class_name_and_method_name
    errors.add(:base, "Invalid Class/Method") unless class_name_or_method_name_is_valid?
  end

  def class_name_or_method_name_is_valid?
    class_name = condition_implementation&.reference_1.presence || ""
    _class     = TranstechHelper.get_class(class_name).presence
    _method_name = condition_implementation&.reference_2&.to_s
    _class.present? && _class.respond_to?(_method_name.parameterize.underscore)
  end

  def is_condition_met?(task_rule, called_for)
    return false unless condition_implementation.present?
    class_name  = condition_implementation&.reference_1&.to_s
    method_name = condition_implementation&.reference_2&.to_s
    method_name = method_name.parameterize.underscore
    _class     = TranstechHelper.get_class(class_name)
    return false unless _class.present? && _class.respond_to?(method_name.to_sym)
    attrs = {condition_attrs: condition_attrs, task_rule: task_rule, called_for: called_for}
    _class.send(method_name.to_sym, attrs)
  end

  def self.conditions_of_current_company(current_company_id)
    self.where(shipx_customer_id: current_company_id).all
  end
end

# == Schema Information
#
# Table name: conditions
#
#  id                          :integer          not null, primary key
#  condition_name              :string(255)
#  condition_attrs             :text
#  shipx_customer_id           :integer
#  condition_implementation_id :integer
#  creator_id                  :integer
#  updater_id                  :integer
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#
