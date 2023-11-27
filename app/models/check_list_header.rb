class CheckListHeader < ActiveRecord::Base
  has_many :check_list_header_details, :dependent => :destroy	
  has_many :check_list_response_headers
  #attr_accessible :cl_type, :end_date, :name, :start_date
  validates_uniqueness_of           :name, scope: :cl_type,case_sensitive: false, :message => "^Checklist name already present."
  validates_presence_of             :name
  scope :fetch_active, ->(type) { eager_load(:check_list_header_details).where("check_list_headers.cl_type = ? and start_date <= ? and end_date >= ? and check_list_headers.status = ? and check_list_header_details.status = ?", type, Date.today, Date.today, "Active", "Active") }
  scope :search, ->(query) {where("name like ? or cl_type like ?","%#{query}%","%#{query}%")}
  scope  :valid_for_start_date, lambda { |date| where("? BETWEEN start_date AND end_date", date) }
  validate :end_date_is_after_start_date
  validate :default_checklist, :if => Proc.new { |cl| cl.is_default_changed?}
  belongs_to :company
  has_many :facility_checklists,  :dependent => :destroy  

  class << self
    def active_checklists_for(type, user=nil, facility_id=nil, company_id=nil)
      company_id = company_id.presence || user.try(:company_id)
      facility_id = facility_id.presence || user.try(:facility_id)

      query = CheckListHeader.fetch_active(type).order(:start_date)

      list = query.eager_load(:facility_checklists).where("facility_checklists.facility_id = ?", facility_id).all if facility_id.present?
      return list if list.present?

      list = query.where(company_id: [company_id, nil].uniq).all
      list.select(&:is_default?).select { |cl| company_id.present? && cl.company_id == company_id }.presence || list
    end

    def active_checklist_for(type, user=nil, facility_id=nil, company_id=nil)
      active_checklists_for(type, user, facility_id, company_id).first
    end
  end

  private

  def end_date_is_after_start_date
	  return if end_date.blank? || start_date.blank?
	  if end_date < start_date
	    errors.add(:end_date, "cannot be before the start date") 
	  elsif end_date < Date.today
	  	errors.add(:end_date, "cannot be before the today date")
	  end 
  end

  def default_checklist
    if is_default?
      temp = CheckListHeader.where(company_id: company_id,cl_type: cl_type,is_default: true)
      errors.add(:base,"Already default checklist is present for this type #{cl_type}") unless temp.blank?
    end
  end
end

# == Schema Information
#
# Table name: check_list_headers
#
#  id         :integer          not null, primary key
#  name       :string(255)
#  cl_type    :string(255)
#  start_date :date
#  end_date   :date
#  creator_id :integer
#  updater_id :integer
#  created_at :datetime
#  updated_at :datetime
#  status     :string(255)      default("Active")
#  company_id :integer
#  is_default :boolean
#
