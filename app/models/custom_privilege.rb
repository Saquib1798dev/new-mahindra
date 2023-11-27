class CustomPrivilege < ActiveRecord::Base
  belongs_to              :company
  has_many                :subscribed_privileges, as: :privilege, dependent: :destroy
  validates_presence_of   :name, :description
  validates                :name, uniqueness: { scope: :company_id, message: "Custom Privilege already exists" }
  before_save             :company_privilege_symbols_clear_cache
  before_destroy          :company_privilege_symbols_clear_cache

  PREFIX = "__custom_"

  def name=(val)
    write_attribute(:name, val.starts_with?(PREFIX) ? val : PREFIX + val)
  end

  def company_privilege_symbols_clear_cache
    self.company&.company_privilege_symbols_clear_cache
  end

end

# == Schema Information
#
# Table name: custom_privileges
#
#  id                       :integer          not null, primary key
#  name                     :string(255)      not null
#  description              :string(400)      not null
#  company_id               :integer          not null
#  privilege_classification :string(255)
#  creator_id               :integer
#  updater_id               :integer
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#
# Indexes
#
#  idx_custom_privileges_on_company_id_name  (company_id,name) UNIQUE
#
