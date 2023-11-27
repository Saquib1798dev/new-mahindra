class ReusablePackage < ActiveRecord::Base
  COMPANY_ROLE_SHIPPER = 'shipper'
  COMPANY_ROLE_SERVICE_PROVIDER = 'service_provider'
  VALID_COMPANY_ROLES = [COMPANY_ROLE_SHIPPER, COMPANY_ROLE_SERVICE_PROVIDER]

  belongs_to :company
  belongs_to :product
  
  validates_presence_of    :company_id, :company_role, :label
  validates_inclusion_of   :company_role, in: VALID_COMPANY_ROLES
  validates_uniqueness_of  :label, :scope => [:company_id], allow_blank: false, :message => '^Reusable label already configured'


  def self.reusable_labels_for(label, participants={})
    return [] unless label.present?
    self.where(label: label).
      where(company_id: participants.values_at(:shipper_id, :service_provider_id).uniq).
      select { |l| (l.company_role == COMPANY_ROLE_SHIPPER && l.company_id == participants[:shipper_id]) ||
                     (l.company_role == COMPANY_ROLE_SERVICE_PROVIDER && l.company_id == participants[:service_provider_id]) }
  end
  
  def active_lrs(outsourced=false)
    return [] unless [COMPANY_ROLE_SERVICE_PROVIDER, COMPANY_ROLE_SHIPPER].include?(company_role)
    query = case company_role
            when COMPANY_ROLE_SHIPPER then Lr.where(shipper_id: company_id)
            when COMPANY_ROLE_SERVICE_PROVIDER then Lr.where(service_provider_id: company_id)
            end
    lrs = PackageItem.active_lrs(query, label)
    lrs = outsourced ? lrs.select(&:outsourced?) : lrs.reject(&:outsourced?)
  end

end

# == Schema Information
#
# Table name: reusable_packages
#
#  id           :integer          not null, primary key
#  label        :string(255)
#  company_id   :integer
#  product_id   :integer
#  company_role :string(255)
#  creator_id   :integer
#  updater_id   :integer
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
# Indexes
#
#  index_reusable_packages_on_company_id  (company_id)
#  index_reusable_packages_on_product_id  (product_id)
#
