class CompanyPrivilege < ActiveRecord::Base
  belongs_to              :company
  has_many                :subscribed_company_privileges, dependent: :destroy
  has_many                :subscribed_privileges, as: :privilege, dependent: :destroy
  has_many                :custom_reports, foreign_key: :privilege_id, dependent: :destroy
  #validates_presence_of   :name, :description, :privilege_classification
  validates_presence_of    :name, :description 
  validates_uniqueness_of :name
  
  def self.ct_operator_privilege_id
    [CompanyPrivilege.where(name: 'ct_operator').map(&:id).try(:first).presence, CompanyPrivilege.where(name: 'ct_operator_v2').map(&:id).try(:first).presence].compact
  end

  def self.ct_account_manager_privilege_id
    CompanyPrivilege.where(name: 'ct_account_manager_v2').map(&:id).first
  end

  def self.ct_supervisor_privilege_id
    [CompanyPrivilege.where(name: 'ct_supervisor').map(&:id).try(:first).presence, CompanyPrivilege.where(name: 'ct_supervisor_v2').map(&:id).try(:first).presence].compact
  end

end

# == Schema Information
#
# Table name: company_privileges
#
#  id                       :integer          not null, primary key
#  name                     :string(255)
#  description              :string(400)
#  created_at               :datetime
#  updated_at               :datetime
#  privilege_classification :string(255)
#
# Indexes
#
#  index_company_privileges_on_name  (name)
#
