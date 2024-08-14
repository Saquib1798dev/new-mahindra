class CompanyGroupCompany < ActiveRecord::Base
 # attr_accessible :parent_id, :company_id, :company_group_id
  belongs_to :company_group
  belongs_to :company
  belongs_to :parent, class_name: 'Company'
end