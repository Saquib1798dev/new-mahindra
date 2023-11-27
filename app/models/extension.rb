class Extension < ActiveRecord::Base
  belongs_to :company
  belongs_to :managed_by_company, class_name: 'Company'
  before_validation :strip_role
  validates		:extension_point, :role, :company_id, :class_name, :method_name, :presence => true
  validate :validate_class_and_method_names
  validate :validate_extns_and_role_match
  validate :check_for_duplicate_impls
  

  def self.extension_points_for_type(type)
    if type == "Notifier"
      emrl = EventMasterRecord.where('notification_master_record_id is not null').preload(:notification_master_record)
      roles = emrl.map { |em| em.notification_master_record.try(:template_base_name, EventNotificationSubscription::SERVICE_USER) }.flatten.compact
      roles_list = roles.map { |a| [a, a, { "data_eligible_roles" => "service_user" }] }
      roles = emrl.map { |em| em.notification_master_record.try(:template_base_name, EventNotificationSubscription::SERVICE_PROVIDER) }.flatten.compact
      roles_list += roles.map { |a| [a, a, { "data_eligible_roles" => "service_provider" }] }
    else
      roles_list = CategoryCode.where(category: "Extension Point", 
                                      reference_1: type).
                     map{ |a| [a.name, a.name, { "data_eligible_roles" => a.reference_2 }] }
    end
    roles_list
  end

  def eligible_roles
    if extension_point_type == "Notifier"
      extension_point.starts_with?('service_provider') ? ["service_provider"] : ["service_user"]
    else
      CategoryCode.code_objects_for_name(extension_point, "Extension Point", nil).map(&:reference_2).first.to_s.split(",").map(&:strip)
    end
  end

  def validate_class_and_method_names
    errors.add(:base, "Class/Method is invalid") unless has_valid_impl?
  end

  def has_valid_impl?
    return false if class_name.blank? || method_name.blank?
    kclass = TranstechHelper.get_class(class_name)
    kclass.present? && kclass.method_defined?(method_name) 
  end

  def validate_extns_and_role_match
    errors.add(:base, "Extension point & role not matching") unless has_valid_extns_and_role?
  end

  def has_valid_extns_and_role?
    if extension_point_type == "Interface Mapping"
      return true
    elsif extension_point_type == "Notifier"
      valid_role = extension_point.starts_with?("service_provider") ? "service_provider" : "service_user"
      return role == valid_role
    else
      valid_roles = CategoryCode.where(category: "Extension Point", reference_1: extension_point_type, name: extension_point).pluck(:reference_2).first
      return valid_roles.present? && valid_roles.include?(role)
    end
  end

  def check_for_duplicate_impls
    errors.add(:base, "Class and Method for this extension point is already exists") if duplicate_impls_exists?
  end

  def duplicate_impls_exists?
    Extension.where(extension_point: extension_point, role: role, extension_point_type: extension_point_type, company_id: company_id,
       class_name: class_name, method_name: method_name).where('id != ?', self.id).exists?
  end

  def strip_role
    self.role = role.to_s.strip
  end
end

# == Schema Information
#
# Table name: extensions
#
#  id                    :integer          not null, primary key
#  extension_point       :string(255)
#  role                  :string(255)
#  company_id            :integer
#  class_name            :string(255)
#  method_name           :string(255)
#  creator_id            :integer
#  updater_id            :integer
#  created_at            :datetime
#  updated_at            :datetime
#  extension_point_type  :string(255)
#  managed_by_company_id :integer
#  description           :string(255)
#
