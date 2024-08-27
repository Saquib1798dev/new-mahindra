class CompanyRelation < ActiveRecord::Base
  # stampable

  belongs_to    :company,         :class_name => 'Company', :foreign_key => :first_company_id
  belongs_to    :second_company,  :class_name => 'Company'

  # Needed only to keep fixture loading happily working
  belongs_to    :first_company,   :class_name => 'Company'

  after_create  :create_company_relationship # tmp method

  private
  def create_company_relationship
    CompanyRelationship.create(:customer_id => first_company_id, :vendor_id => second_company_id, :is_primary_customer => is_primary_customer)
  end

end

# == Schema Information
#
# Table name: company_relations
#
#  id                  :integer          not null, primary key
#  first_company_id    :integer
#  second_company_id   :integer
#  created_at          :datetime
#  updated_at          :datetime
#  creator_id          :integer
#  updater_id          :integer
#  is_primary_customer :boolean
#
# Indexes
#
#  index_company_relations_on_first_company_id  (first_company_id)
#
