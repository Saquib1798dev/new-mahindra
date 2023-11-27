class PaymentTid < ActiveRecord::Base

  serialize    :config, Hash

  belongs_to   :company 
  belongs_to   :payment_account
  has_many     :facility_relationships, class_name: PaymentTidFacilityRelationship
  has_many     :facility, through: :facility_relationships
  has_many     :payments    
  validates_presence_of :name, :company_id,:impl_class
  validate     :validate_payment_account
  validate     :validate_facility_association, on: :update, if: Proc.new { |t| t.changes[:is_active].present? && t.is_active.blank? }
  before_destroy     :can_delete?
  validates_uniqueness_of  :name, scope: :company_id, :message => "^Payment TID already exists"

  def self.default_config_for(klass_name)
    klass = TranstechHelper.get_class(klass_name)
    klass.respond_to?(:build_payment_tid_config) ? klass.send(:build_payment_tid_config) : {}
  end

  def payment_gateway
    @payment_gateway ||= PaymentIntegration::Factory.create(self)
  end
    
  def validate_payment_account
    return unless payment_account_id.present?
    entity = payment_account&.payment_account_entity
    entity_company_id = case entity
                        when Facility then entity.company_id
                        when Company then entity.id
                        end
    valid = payment_account&.active? &&
      entity_company_id.present? &&
      entity_company_id == self.company_id

    errors.add(:payment_account_id, "is inactive or invalid.") unless valid
  end

  def validate_facility_association
    errors.add(:base, "Payment TID is accossiated to facilty.") if facility_relationships.present?
  end
  
  def can_delete?
    validate_facility_association
    errors.blank? #return false if there are errors
  end
  
  def editable_config
    _config = self.config.presence || {}
    secret_keys = payment_gateway.respond_to?(:restricted_tid_attrs) && payment_gateway.restricted_tid_attrs || []
    _config.remove(*secret_keys)
  end

end

# == Schema Information
#
# Table name: payment_tids
#
#  id                 :integer          not null, primary key
#  name               :string(50)
#  company_id         :integer
#  is_active          :boolean
#  is_default         :boolean
#  config             :text
#  impl_class         :string(50)
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  creator_id         :integer
#  updater_id         :integer
#  payment_account_id :integer
#
# Indexes
#
#  idx_tids_company_id_active  (company_id,is_active)
#
