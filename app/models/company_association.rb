require 'memoist'
class CompanyAssociation < ActiveRecord::Base
  extend Memoist
  # extend ActiveSupport::Memoizable
  has_many :companies
end

# == Schema Information
#
# Table name: company_associations
#
#  id         :integer          not null, primary key
#  name       :string(255)
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  creator_id :integer
#  updater_id :integer
#
