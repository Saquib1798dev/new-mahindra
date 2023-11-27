class ProvidedServiceOption < ActiveRecord::Base
  belongs_to            :provided_service
  belongs_to            :service_option
  #has_many              :lane_services, :dependent => :destroy
  #has_many              :contracts, :dependent => :destroy
  has_many              :lane_services
  has_many              :contracts
  has_many              :service_products, as: :grouping, dependent: :destroy
  has_one               :service, through: :provided_service
  has_one               :service_provider, through: :provided_service
  has_one               :calendar, as: :calendarable, dependent: :destroy
  belongs_to            :rateable_provided_service_option, class_name: 'ProvidedServiceOption'
  belongs_to            :transit_provided_service_option, class_name: 'ProvidedServiceOption'

#  validates_presence_of :provided_service_id, :service_option_id
  validate              :check_service_option_id?
  validate              :valid_rateable_provided_service_option?
  validate              :valid_transit_provided_service_option?
  validate              :name_exists
  delegate              :service_provider_id, to: :provided_service
  delegate              :provided_to_customer, :billed_to_customer, :provided_by_vendor, :billed_by_vendor, :applicable_date_mandatory, :complete_on_create, :is_inter_branch, :is_credit_debit_note_service, to: :provided_service
  delegate              :label_for_ref_1, :label_for_ref_2, :label_for_ref_3, :label_for_ref_4, :label_for_ref_5, :default_tds_percentage_id, to: :provided_service
  attr_accessor         :name,                :should_be_saved_in_db

  def name
    custom_name.presence || service_option.full_name
  end

  def short_name
    custom_name.presence || service_option.name
  end

  def service_option_full_name(current_company)
    service_option_name = current_company.get_company_provided_service_options(service_option_id).try(:custom_name)
    so_name = custom_name.presence || service_option_name.presence
    so_name || service_option.name
  end

  def service_option_name
    service_option&.full_name
  end

  def is_full_load_service?
    service_option&.is_full_load_service?
  end

  def is_part_load_service?
    service_option.try(:is_part_load_service?)
  end

  def is_hub_and_spoke?
    service_option.is_hub_and_spoke?
  end

  def normal?
    service_option.normal?
  end

  def service_id
    service_option.try(:service_id)
  end

  def rateable_provided_service_option_id
    read_attribute(:rateable_provided_service_option_id).presence || id
  end

  def transit_provided_service_option_id
    read_attribute(:transit_provided_service_option_id).presence || id
  end

  # def service
  #   service_option.try(:service)
  # end

  def active?
    !is_disabled?
  end

  def service_category_type
    provided_service&.service&.service_category&.category_type
  end

  def service_category_name
    provided_service&.service&.service_category&.name
  end

  def all_related_psos_by_company_id
    @all_related_psos_by_company_id ||= Hash[service_option.provided_service_options.preload(:provided_service).map{|p| [p.provided_service&.service_provider_id, p]}]
  end

  def overriden_provided_supplementary_service_for_customer(customer, check_if_customer=true)
    return self unless provided_to_customer
    return nil if !customer.present? || (check_if_customer && !provided_service&.service_provider&.primary_customer?(customer.id))
    all_related_psos_by_company_id[customer.id] || self #If override present, return that, else return self.
  end

  def can_customer_be_provided_supplementary_service(customer, check_if_customer = true)
    return false unless provided_to_customer
    return false if !customer.present? || (check_if_customer && !provided_service&.service_provider&.primary_customer?(customer.id))
    overriden_provided_supplementary_service_for_customer(customer, check_if_customer) == self ? self.provided_to_customer : overriden_provided_supplementary_service_for_customer(customer)&.provided_by_vendor
  end

  def can_customer_be_billed_for_supplementary_service(customer, check_if_customer=true)
    return billed_to_customer if provided_service&.is_inter_branch && (customer&.id == provided_service&.service_provider_id)
    return false unless can_customer_be_provided_supplementary_service(customer, check_if_customer) #Can't bill if can't be provided
    overriden_provided_supplementary_service_for_customer(customer, check_if_customer) == self ? self.billed_to_customer : overriden_provided_supplementary_service_for_customer(customer, check_if_customer)&.billed_by_vendor
  end

  def supplementary_service_providable_customers
    customers =  provided_service&.service_provider&.primary_customers.select('companies.id, companies.name')
    if self.provided_to_customer
      non_override_company_ids = all_related_psos_by_company_id.select{|sp_id, ps| !ps.provided_by_vendor }.keys
      customers = customers.where("companies.id not in (?)", non_override_company_ids) if non_override_company_ids.present?
    else
      # override_company_ids = all_related_psos_by_company_id.select{|sp_id, ps| ps.provided_by_vendor }.keys
      # customers = customers.where("companies.id in (?)", override_company_ids) if override_company_ids.present? # As per pragnya suggestion by default we are return false when self.provided_to_customer
      customers = []
    end
    service_providable_customers = customers.map{|c| {company: c, billed_to_customer: all_related_psos_by_company_id[c.id].present? ? all_related_psos_by_company_id[c.id]&.billed_by_vendor : self.billed_to_customer } } if customers.present?
    if service_providable_customers.blank?
      [{company: provided_service&.service_provider, billed_to_customer: self.billed_to_customer}]
    else
      service_providable_customers
    end
  end
    
  def provided_supplementary_service_for_vendor(vendor)
    # This is actually provided service option and not provided service
    return nil if !vendor.present? || !(provided_service&.service_provider&.vendor?(vendor) || provided_service&.service_provider_id == vendor&.id) #in case vendor and sp of provided are same
    _provided_service_option = vendor&.provided_supplementary_service_options&.find_by_service_option_id(self.service_option&.id)
    _provided_service_option&.provided_to_customer && _provided_service_option&.active? ? _provided_service_option : nil
  end

  def can_vendor_provide_provided_supplementary_service(vendor)
    return false unless provided_by_vendor
    provided_supplementary_service_for_vendor(vendor).present?
  end

  def can_vendor_bill_for_provided_supplementary_service(vendor)
    return false unless can_vendor_provide_provided_supplementary_service(vendor)
    provided_supplementary_service_for_vendor(vendor)&.billed_to_customer || false
  end

  def vendors_that_can_bill_this_ps
    return @vendors_that_can_bill_this_ps if @vendors_that_can_bill_this_ps.present?
    if billed_by_vendor
      vendors = provided_service&.service_provider&.vendors.where(type: 'ServiceProvider').includes(:all_provided_services)
      @vendors_that_can_bill_this_ps = vendors.select{|v| true if v.all_provided_services.detect{|ps| ps.service_id == service_id && ps.billed_to_customer}.present?}
    else
      @vendors_that_can_bill_this_ps = []
    end
  end

  def vendors_that_can_provide_this_ps
    return @vendors_that_can_provide_this_ps if @vendors_that_can_provide_this_ps.present?
    if provided_by_vendor
      query = ServiceProvider.where(id: self.provided_service&.service_provider&.vendor_ids).joins(:all_provided_services, :all_provided_service_options)
      query = query.where("provided_services.provided_to_customer = ? AND provided_services.service_id = ? AND provided_service_options.is_disabled = ? AND provided_service_options.service_option_id = ?", true, self.service_id, false, self.service_option_id)
      @vendors_that_can_provide_this_ps = query.preload(provided_supplementary_service_options: :provided_service)
    else 
      @vendors_that_can_provide_this_ps = []
    end
  end

  def vendors_to_provide_supplementary_services
    if provided_by_vendor
      vendors_that_can_provide_this_ps.map{|v| {company: v, billed_by_vendor: v.provided_supplementary_service_options.detect{|psso| psso.active? && psso.service_option_id = service_option_id && psso.provided_to_customer }.try(:billed_to_customer) || false}} if vendors_that_can_provide_this_ps.present?
    else 
      [{company: provided_service&.service_provider, billed_by_vendor: billed_to_customer} ]
    end
  end

  def display_service_code_and_desc
    str = name
    str += "(#{service.try(:code)}:#{service.description})"  if service.try(:code).present? || service.try(:description).present?
    str
  end

  def special_services
    service&.special_services
  end

  def special_service_names
    special_services&.map(&:name)&.compact || []
  end

  private

  def valid_rateable_provided_service_option?
    return true if read_attribute(:rateable_provided_service_option_id).blank? || service_provider_id.blank?
    errors.add(:base, "Invalid rateable service") unless service_provider_id == rateable_provided_service_option.try(:service_provider_id)
  end

  def valid_transit_provided_service_option?
    return true if read_attribute(:transit_provided_service_option_id).blank? || service_provider_id.blank?
    errors.add(:base, "Invalid transit time service") unless service_provider_id == transit_provided_service_option.try(:service_provider_id)
  end

  def check_service_option_id?
    errors.add(:base, "^ Selected Service doesn't have Service Option") if service_option_id.blank?
  end

  def name_exists
    return unless (self.service_category_type || self.service_option&.service&.service_category&.category_type) == ServiceCategory::TYPE_SUPPLEMENTARY
    return unless self.provided_service.present? # While creating provided service is not present. And thus it doesn't work. This is taken care in controller itself for create
    existing_names = ([self.provided_service&.service_provider&.provided_supplementary_service_options&.includes(service_option: [:service])&.reject{|pso| pso.id == self.id}&.map{|pso| pso.name} ]+ 
                      [self.provided_service&.shipper&.subscribed_supplementary_service_options&.includes(service_option: [:service])&.reject{|pso| pso.id == self.id}&.map{|pso| pso.name}]).flatten.compact
    # we should also check with name and not just custom name. Will fix if required later.
    errors.add(:base, "A service with this name already exists") if existing_names.include?(self.custom_name) 
  end

end

# == Schema Information
#
# Table name: provided_service_options
#
#  id                                      :integer          not null, primary key
#  provided_service_id                     :integer
#  service_option_id                       :integer
#  created_at                              :datetime
#  updated_at                              :datetime
#  custom_name                             :string(255)
#  rateable_provided_service_option_id     :integer
#  transit_provided_service_option_id      :integer
#  is_self_pickup                          :boolean          default(FALSE)
#  challan_billing_for_outsourced_delivery :boolean
#  is_disabled                             :boolean          default(FALSE)
#  physical_pod_required                   :boolean          default(FALSE)
#  ptl_tracking_required                   :boolean          default(FALSE)
#
# Indexes
#
#  index_provided_service_options_on_provided_service_id  (provided_service_id)
#
