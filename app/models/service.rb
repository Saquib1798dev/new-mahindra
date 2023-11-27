class Service < ActiveRecord::Base

  TRANSPORT_MODE_ROAD = 'Road'
  TRANSPORT_MODE_RAIL = 'Rail'
  TRANSPORT_MODE_AIR  = 'Air'
  TRANSPORT_MODE_SHIP = 'Ship'

  VALID_TANSPORTATION_MODES = [TRANSPORT_MODE_ROAD, TRANSPORT_MODE_RAIL, TRANSPORT_MODE_AIR, TRANSPORT_MODE_SHIP]

  belongs_to                    :service_category
  has_many                      :service_options, :dependent => :destroy
  has_many                      :provided_services, :dependent => :destroy
  has_many                      :special_services
  has_many                      :subscribed_charges,  :as => :subscribed_to, :dependent => :destroy
  accepts_nested_attributes_for :service_options, :allow_destroy => true,
                                :reject_if => proc { |attrs| attrs["name"].blank? }
  validates_presence_of         :name, :service_category_id

  # TODO Do we really need min_weight and max_weight in this table?
  validates_numericality_of     :min_weight, :greater_than_or_equal_to => 0, :allow_nil => true
  validates_numericality_of     :max_weight, :greater_than_or_equal_to => 0, :allow_nil => true

  validates_numericality_of :applicable_service_tax_rate1, :greater_than_or_equal_to => 0 , :less_than_or_equal_to => 15,  :allow_nil =>true
  validates_numericality_of :cgst_rate1, :greater_than_or_equal_to => 0 , :less_than_or_equal_to => 25,  :allow_nil =>true
  validates_numericality_of :sgst_rate1, :greater_than_or_equal_to => 0 , :less_than_or_equal_to => 25,  :allow_nil =>true
  validates_numericality_of :igst_rate1, :greater_than_or_equal_to => 0 , :less_than_or_equal_to => 25,  :allow_nil =>true
  validates_numericality_of :applicable_service_tax_rate2, :greater_than_or_equal_to => 0 , :less_than_or_equal_to => 15,  :allow_nil =>true
  validates_numericality_of :cgst_rate2, :greater_than_or_equal_to => 0 , :less_than_or_equal_to => 25,  :allow_nil =>true
  validates_numericality_of :sgst_rate2, :greater_than_or_equal_to => 0 , :less_than_or_equal_to => 25,  :allow_nil =>true
  validates_numericality_of :igst_rate2, :greater_than_or_equal_to => 0 , :less_than_or_equal_to => 25,  :allow_nil =>true
  validates :transportation_mode, inclusion: { in: VALID_TANSPORTATION_MODES }, allow_nil: true

  attr_accessor                 :service_category_name
  before_validation             :set_service_category_id
  before_validation             :set_service_options_for_supplementary_services, if: Proc.new {|service| self.service_category&.category_type == ServiceCategory::TYPE_SUPPLEMENTARY}

  def is_full_load
    !is_partial_load && !is_hub_and_spoke && transportation_service?
  end

  def service_opts
    service_options.collect { |opt| opt.name }.join(", ")
  end

  def self.name_and_id_list(service_category=nil)
    all_services = service_category.nil? ? all : all.select { |s| s.service_category == service_category }
    all_services.collect { |s| [s.name, s.id] }
  end

  def self.services_for_category(category_type=nil)
    all_services = category_type.nil? ? all : all.select { |s| s.service_category&.category_type == category_type }
  end

  def service_option_ids
    service_options.collect { |s| s.id }
  end
  
  def ftl_service?
    is_full_load
  end

  def is_supplementary_service?
    service_category&.category_type == ServiceCategory::TYPE_SUPPLEMENTARY
  end

  def self.ftl_service
    @ftl_service ||= self.all.select { |s| s.is_full_load }.first
  end

  def self.ftl_service_name
    if @ftl_service_name.blank?
      ftl = self.ftl_service
      @ftl_service_name = ftl ? ftl.name : ""
    end
    @ftl_service_name
  end

  def self.partial_load_service
    @partial_load_service ||= self.all.select { |s| s.is_partial_load && !s.is_hub_and_spoke }.first
  end

  def self.partial_load_service_name
    if @partial_load_service_name.blank?
      partial_load = self.partial_load_service
      @partial_load_service_name = partial_load ? partial_load.name : ""
    end
    @partial_load_service_name
  end

  def default_service_option
    normal_option = service_options.detect{|sop| sop.normal?}
    normal_option.present? ? normal_option : service_options.first
  end

  def transportation_service?
    service_category.try(:category_type) == ServiceCategory::TYPE_TRANSPORTATION
  end

  def tax_rate_hash(count=1)
    return {} unless send("effective_start#{count}").present?
    Hash.new.tap do |h|
      h[:tax_rate] = send("applicable_service_tax_rate#{count}")
      h[:cgst_rate] = send("cgst_rate#{count}")
      h[:sgst_rate] = send("sgst_rate#{count}")
      h[:igst_rate] = send("igst_rate#{count}")
      h[:cess1_name] = send("rate#{count}_cess1_name")
      h[:cess1_rate] = send("rate#{count}_cess1_rate")
      h[:cess2_name] = send("rate#{count}_cess2_name")
      h[:cess2_rate] = send("rate#{count}_cess2_rate")
    end
  end

  def tax_rates
    Hash.new.tap do |tax_rate|
      tax_rate[effective_start1] = tax_rate_hash(1) if effective_start1.present?
      tax_rate[effective_start2] = tax_rate_hash(2) if effective_start2.present?
    end
  end

  def service_tax?(effective_start=Date.current)
    active_tax_rate_hash(effective_start)[:tax_rate].to_f > 0
  end

  def service_gst?(effective_start=Date.current)
    h = active_tax_rate_hash(effective_start)
    return false if h.blank?
    h[:cgst_rate].to_f > 0 || h[:sgst_rate].to_f > 0 || h[:igst_rate].to_f > 0 
  end

  def active_tax_rate_hash(effective_start=Date.current)
    ChargeHelperMethods.tax_rate_hash_for(self, effective_start)
  end

  def subscribed_charge_types
    return @subscribed_charge_types unless @subscribed_charge_types.nil?
    @subscribed_charge_types = subscribed_charges.map(&:charge_type)
  end

  def igst_applicable?
    igst_applicable.nil? ? true : igst_applicable
  end

  private
  def set_service_category_id
    if service_category_name.present?
      sc = ServiceCategory.find_by_name(service_category_name)
      self.service_category_id = sc.id if sc.present?
    end
  end

  def set_service_options_for_supplementary_services 
    unless service_options.present?
      service_options.build({name: "DEFAULT"})
    end
   end

end

# == Schema Information
#
# Table name: services
#
#  id                           :integer          not null, primary key
#  name                         :string(255)
#  is_partial_load              :boolean
#  min_weight                   :decimal(12, 3)
#  max_weight                   :decimal(12, 3)
#  is_hub_and_spoke             :boolean
#  created_at                   :datetime
#  updated_at                   :datetime
#  service_category_id          :integer
#  effective_start1             :date
#  applicable_service_tax_rate1 :float            default(0.0)
#  effective_start2             :date
#  applicable_service_tax_rate2 :float            default(0.0)
#  rate1_cess1_name             :string(256)
#  rate1_cess1_rate             :float            default(0.0)
#  rate1_cess2_name             :string(256)
#  rate1_cess2_rate             :float            default(0.0)
#  rate2_cess1_name             :string(256)
#  rate2_cess1_rate             :float            default(0.0)
#  rate2_cess2_name             :string(256)
#  rate2_cess2_rate             :float            default(0.0)
#  code                         :string(255)
#  description                  :string(255)
#  cgst_rate1                   :float            default(0.0)
#  sgst_rate1                   :float            default(0.0)
#  igst_rate1                   :float            default(0.0)
#  cgst_rate2                   :float            default(0.0)
#  sgst_rate2                   :float            default(0.0)
#  igst_rate2                   :float            default(0.0)
#  transportation_mode          :string(255)
#
# Indexes
#
#  index_services_on_id  (id)
#
