class CategoryCodeType < ActiveRecord::Base

  has_many :category_codes , :foreign_key => :category, :primary_key => :category,  :dependent => :destroy

end

# == Schema Information
#
# Table name: category_code_types
#
#  id                        :integer          not null, primary key
#  category                  :string(50)
#  reference_1_desc          :string(50)
#  reference_2_desc          :string(50)
#  reference_3_desc          :string(50)
#  reference_4_desc          :string(50)
#  reference_5_desc          :string(50)
#  managed_by_shipx_customer :boolean
#  creator_id                :integer
#  updater_id                :integer
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  reference_1_type          :string(255)
#  reference_2_type          :string(255)
#  reference_3_type          :string(255)
#  reference_4_type          :string(255)
#  reference_5_type          :string(255)
#
# Indexes
#
#  index_category_code_types_on_category  (category)
#
