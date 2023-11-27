class ProvidedService < ActiveRecord::Base
  SELL_SIDE       = 'Sell'
  BUY_SIDE        = 'Buy'
  BOTH_SIDE       = 'Both'
  SERVICE_FOR = [SELL_SIDE, BUY_SIDE, BOTH_SIDE]
  belongs_to                    :service_provider
  belongs_to                    :service
  belongs_to :shipper,  :foreign_key =>  'service_provider_id'
  belongs_to  :default_tds,  :class_name => 'CategoryCode', foreign_key: :default_tds_percentage_id

  has_many                      :provided_service_options, :dependent => :destroy
  has_many                      :service_items
  has_many                      :subscribed_charges,  :as => :subscribed_to, :dependent => :destroy

  accepts_nested_attributes_for :provided_service_options, :allow_destroy => true

  validates_presence_of         :service_provider_id, :service_id
  validates_numericality_of     :min_units, :greater_than_or_equal_to => 0, :allow_nil => true
  validates_numericality_of     :max_units, :greater_than_or_equal_to => 0, :allow_nil => true
  validate                      :check_for_service_options
  validate                      :validate_is_inter_branch_or_provided_by_vendor
  validate                      :validate_provided_and_billed_by_vendor
  validate                      :validate_provided_and_billed_to_customer
  before_save                   :delete_unselected_provided_service_options
  delegate                      :transportation_service?, :to => :service
  validates_uniqueness_of       :service_id, scope: [:service_provider_id]
  attr_accessor                 :should_be_saved_in_db

  audited associated_with: :service_provider, allow_mass_assignment: true
  #has_associated_audits


  # Better to make default value in DB zero instead of doing this.
  def min_weight
    w = read_attribute(:min_units)
    is_partial_load && w.nil? ? 0 : w
  end

  def max_weight
    w = read_attribute(:max_units)
    is_partial_load && w.nil? ? 0 : w
  end

  def validate_is_inter_branch_or_provided_by_vendor
    if is_inter_branch && provided_by_vendor
      errors[:base] << "Specify either a Inter branch service or a service provided by vendor, not both"
    end
  end
  
  def validate_provided_and_billed_by_vendor
    if !provided_by_vendor && billed_by_vendor
      errors[:base] << "Service cannot be billed by vendor when not provided by vendor"
    end
  end

  def validate_provided_and_billed_to_customer
    if !provided_to_customer && billed_to_customer
      errors[:base] << "Service cannot be billed to customer when not provided to customer"
    end
  end

  def in_weight_range?(weight)
    if service.is_partial_load && weight
      return min_weight <= weight && max_weight >= weight
    end
    false
  end

  def service_opts
    provided_service_options.collect { |opt| opt.short_name }.join(", ")
  end

  def is_credit_debit_service?(type)
    return false if type.nil?

    if type == "customer" 
       return true if is_credit_debit_note_service == true && provided_to_customer == true
    else
       return true if is_credit_debit_note_service == true && provided_by_vendor == true
    end
  end

  def name
    service.name if service
  end
  
  def is_full_load
    service.is_full_load if service
  end

  def is_partial_load
    service.is_partial_load if service
  end

  alias :ftl_service? :is_full_load
  alias :ltl_service? :is_partial_load

  def existing_service_option_ids
   provided_service_options.collect { |p| p.service_option_id }.uniq
  end

  def build_provided_service_options
    service_option_ids = service.service_option_ids
    provided_service_option_ids  = existing_service_option_ids
    service_option_ids.each do |so_id|
      unless provided_service_option_ids.include?(so_id)
        self.provided_service_options.build(:provided_service_id => id, :service_option_id => so_id)
      end
    end
    self.provided_service_options.each { |s| s.should_be_saved_in_db = true unless s.new_record? }
  end

  def build_vendor_provided_service_options(company_id)
    service_options_ids = provided_service_options.map(&:service_option_id)
    company = Company.find_by_id(company_id)
    if company.is_a?(ServiceProvider)
      exist_ps = company.provided_services.find_by_service_id(service_id)
    else
      exist_ps = company.subscribed_services.find_by_service_id(service_id)
    end
    exist_ps_ids = exist_ps.present? ? exist_ps.provided_service_options.where("is_disabled = ?",false).map(&:service_option_id) : []

    provided_service_option_ids = exist_ps_ids - service_options_ids
    provided_service_option_ids.each do |so_id|
      self.provided_service_options.build(:provided_service_id => id, :service_option_id => so_id)
    end
    self.provided_service_options.each { |s| s.should_be_saved_in_db = true unless s.new_record? }
  end

  def get_company_provided_service_options(so_id)
    provided_service_options.detect{|pso| pso.service_option_id == so_id}
  end

  def subscribed_charge_types
    return @subscribed_charge_types unless @subscribed_charge_types.nil?
    @subscribed_charge_types = subscribed_charges.map(&:charge_type).presence || service.try(:subscribed_charge_types)
  end

  def default_tds_percentage
    default_tds&.name
  end

  private

  def delete_unselected_provided_service_options
    provided_service_options.each do |s|
      s.destroy if s.should_be_saved_in_db == "false"
    end
    true
  end

  def check_for_service_options
    if (provided_service_options.size < 1) ||
      (provided_service_options.all?{|pso| pso.should_be_saved_in_db == "false"})
      errors.add(:base, "At least one option should be selected") 
    end
  end

end

# == Schema Information
#
# Table name: provided_services
#
#  id                           :integer          not null, primary key
#  service_provider_id          :integer
#  service_id                   :integer
#  min_units                    :decimal(12, 3)
#  max_units                    :decimal(12, 3)
#  created_at                   :datetime
#  updated_at                   :datetime
#  uom                          :string(20)
#  outsourced                   :boolean          default(FALSE)
#  service_tax_exempt           :boolean          default(FALSE)
#  provided_to_customer         :boolean
#  provided_by_vendor           :boolean
#  billed_to_customer           :boolean
#  billed_by_vendor             :boolean
#  label_for_ref_1              :string(50)
#  label_for_ref_2              :string(50)
#  label_for_ref_3              :string(50)
#  label_for_ref_4              :string(50)
#  label_for_ref_5              :string(50)
#  applicable_date_mandatory    :boolean
#  auto_recompute_eta           :boolean          default(FALSE)
#  default_tds_percentage_id    :integer
#  service_for                  :string(10)       default("Both")
#  complete_on_create           :boolean
#  is_inter_branch              :boolean          default(FALSE)
#  is_credit_debit_note_service :boolean          default(FALSE)
#
# Indexes
#
#  index_provided_services_on_service_provider_id  (service_provider_id)
#
