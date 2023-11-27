class CustomReport < ActiveRecord::Base
  CUSTOM_REPORT_PRIVILEGE_CLASSIFICATION = 'Custom Reports'
  validates_presence_of :name
  validates_presence_of :privilege_id
  validates_presence_of :report_url
  belongs_to :privilege, class_name: 'CompanyPrivilege'

  def self.privilege_list
    CompanyPrivilege.where(privilege_classification: CUSTOM_REPORT_PRIVILEGE_CLASSIFICATION).map { |p| [p.description, p.id] }
  end

  def privilege_description
    privilege.try(:name)
  end

  def privilege_name
    privilege.try(:name)
  end

  def url(user = nil)
    report_url.to_s.gsub("@@uid", user.try(:id).to_s).gsub("@@privilege_id", privilege_id.to_s)
  end

end

# == Schema Information
#
# Table name: custom_reports
#
#  id           :integer          not null, primary key
#  name         :string(255)
#  privilege_id :integer
#  report_url   :string(255)
#  creator_id   :integer
#  updater_id   :integer
#  created_at   :datetime
#  updated_at   :datetime
#
