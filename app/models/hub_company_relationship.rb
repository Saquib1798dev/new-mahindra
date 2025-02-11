class HubCompanyRelationship < ActiveRecord::Base
  #attr_accessible :hub_company_id, :vendor_id
  
  belongs_to      :hub_company,             :class_name => 'Company', :foreign_key => :hub_company_id
  belongs_to      :master_company,          :class_name => 'Company', :foreign_key => :vendor_id

end

# == Schema Information
#
# Table name: hub_company_relationships
#
#  id             :integer          not null, primary key
#  vendor_id      :integer
#  hub_company_id :integer
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#
