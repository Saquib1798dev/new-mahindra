class Ct::Group < ActiveRecord::Base
  include TagConcern
  configure_tag purpose: :customer_classification, manage_privileges: :manage_company_tags
  belongs_to :company
  belongs_to :account_manager, class_name: 'User'
  has_many :group_assignments
  has_many :tasks, class_name: 'Ct::Task'
  has_many :supervisor_assignments, class_name: 'Ct::SupervisorAssignment', dependent: :destroy
  has_many :operator_assignments, class_name: 'Ct::OperatorAssignment', dependent: :destroy do
    def in_shift(shift)
      where(shift_id: shift.id)
    end
  end


  serialize :customers_list, Array
  serialize :vendors_list, Array

  validates_presence_of :company_id, :name
  validates_numericality_of :sequence_number, :only_integer => true, :message => "can be integer", :allow_nil => true

  def self.find_best_match(company_id, customer_id, vendor_id)
    groups = self.where(active: true, company_id: company_id).order(:sequence_number)
    groups.find { |group| group.all_customers_list.include?(customer_id)} ||
      groups.find { |group| group.all_customers_list.blank? && group.vendors_list.include?(vendor_id.to_s) } ||
      groups.find { |group| group.all_customers_list.blank? && group.vendors_list.blank? }
  end

  def customers_list
    self.read_attribute(:customers_list).select(&:present?)
  end

  def vendors_list
    self.read_attribute(:vendors_list).select(&:present?)
  end

  def all_customers_list
    return @all_customers_list if @all_customers_list.present?
    @all_customers_list = self.associated_customer_ids_by_tags + self.customers_list.map(&:to_i)
    @all_customers_list.compact.uniq
  end

  def self.find_best_match1(company_id, customer_id=nil, vendor_id=nil)    
    groups = self.where(active: true, company_id: company_id).order(:sequence_number)
    find_groups = groups.find { |group| group.all_customers_list.include?(customer_id)} ||
                 groups.find { |group| group.all_customers_list.blank? && group.vendors_list.include?(vendor_id.to_s) } ||
                 groups.find { |group| group.all_customers_list.blank? && group.vendors_list.blank? }
  end

  def customers_names
    Company.where(id: customers_list).compact.map(&:name).join(", ")
  end

  def vendors_names
    Company.where(id: vendors_list).compact.map(&:name).join(", ")
  end

  def deactivate!
    Ct::Group.transaction do
      self.update_attribute(:active, false)
      Ct::SupervisorAssignment.where(group_id: self.id).delete_all
      Ct::OperatorAssignment.where(group_id: self.id).delete_all
    end
  end

  def fetch_user_groups(user_id)
    GroupAssignment.where(user_id:user_id,group_id:self.id)
  end

  def self.selectable_groups(current_user, company_id)
    @groups = Ct::Group.where(company_id: company_id)
    if current_user.has_privilege?(:ct_supervisor) || current_user.has_privilege?(:ct_supervisor_v2)
      @groups = @groups.eager_load(:supervisor_assignments).where("ct_supervisor_assignments.user_id = ?", current_user)
    elsif current_user.has_privilege?(:ct_account_manager_v2)
      @groups = @groups.where(account_manager_id: current_user)
    end
    @groups
  end

 def shipx_customer
    company&.shipx_customer
  end

  def associated_customer_ids_by_tags
    return [] unless customer_classification_tag_ids.present?
    @associated_customer_ids_by_tags ||= Company.joins(:tag_relationships).where(tag_relationships: {tag_id: customer_classification_tag_ids}).pluck(:id)
  end

end

# == Schema Information
#
# Table name: ct_groups
#
#  id                 :integer          not null, primary key
#  company_id         :integer
#  name               :string(255)
#  customers_list     :string(255)      default("--- []\n")
#  vendors_list       :string(255)      default("--- []\n")
#  created_at         :datetime
#  updated_at         :datetime
#  active             :boolean          default(TRUE)
#  sequence_number    :integer
#  account_manager_id :integer
#
# Indexes
#
#  index_ct_groups_on_company_id  (company_id)
#
