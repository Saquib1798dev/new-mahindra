class CompanyGroup < ActiveRecord::Base
  CUSTOMER = "customer"
  VENDOR  = "vendor"
  COMPANY_TYPES = [CUSTOMER, VENDOR]

  # acts_as_xapian                :texts => [:name, :description]

  validates_uniqueness_of :name, scope: [:holder_id, :company_type]
  before_validation :trim_name_whitespace
  validate :validate_company_type
  # has_many :companies
  has_many :company_group_companies
  has_many :companies, :through => :company_group_companies
  belongs_to :holder, class_name: 'Company'

  def trim_name_whitespace
    self.name&.strip!
  end

  def validate_company_type
    errors.add(:base, "Company type should be Customer/Vendor") unless company_type.blank? || COMPANY_TYPES.include?(company_type)
  end

  def self.fetch_company_group_list(current_company_id, ctype)
    company_group_list = CompanyGroup.where(company_type: [ctype,"",nil], holder_id: current_company_id).map{|cg| [cg.compnay_group_fullname, cg.id]}.unshift(['Select', nil])
  end

  def compnay_group_fullname
    description.present? ? "#{name} (#{description})" : name
  end

  def compnay_group_fullname_with_company_code
    description.present? ? "#{name} - #{holder&.code} (#{description})" : "#{name} - #{holder&.code}"
  end

  def primary_companies
    companies.select{|c| c.vendor_relationships.where(vendor_id: holder_id, is_primary_customer: true).present? }
  end

end

# == Schema Information
#
# Table name: company_groups
#
#  id           :integer          not null, primary key
#  name         :string(255)
#  company_type :string(255)
#  holder_id    :integer
#  description  :string(255)
#  creator_id   :integer
#  updater_id   :integer
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
