class Contract < ActiveRecord::Base
  include CommonTaskEventCreation
  include Xmlable
  include WithScopeConcern
  include AdditionalRefConcern

  # Virtual attributes for the form input
  attr_accessor :company_group

  BILLING_CYCLE_PERIOD_NEVER    = 'never'
  BILLING_CYCLE_PERIOD_SINGLE   = 'single'
  BILLING_CYCLE_PERIOD_DAILY    = 'daily'
  BILLING_CYCLE_PERIOD_WEEKLY   = 'weekly'
  BILLING_CYCLE_PERIOD_MONTHLY  = 'monthly'
  BILLING_CYCLE_PERIODS = [BILLING_CYCLE_PERIOD_NEVER, BILLING_CYCLE_PERIOD_SINGLE, BILLING_CYCLE_PERIOD_DAILY,
                           BILLING_CYCLE_PERIOD_WEEKLY, BILLING_CYCLE_PERIOD_MONTHLY]
  ATTACHED_VEHICLE_BILLING_CYCLE_PERIODS = [BILLING_CYCLE_PERIOD_DAILY, BILLING_CYCLE_PERIOD_WEEKLY, BILLING_CYCLE_PERIOD_MONTHLY]

  BILLING_CYCLE_STARTING_DAY = [['Sunday', 0], ['Monday', 1], ['Tuesday', 2], ['Wednesday', 3], ['Thursday', 4], ['Friday', 5], ['Saturday', 6]]

  WHEN_TO_INVOICE_OPTION_CREATED    = 'created'
  WHEN_TO_INVOICE_OPTION_DISPATCHED = 'dispatched'
  WHEN_TO_INVOICE_OPTION_DELIVERED  = 'delivered'
  WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_POD = 'delivered_with_pod'
  WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_EPOD = 'delivered_with_epod'
  WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_POD_COMMERCIAL = 'delivered_with_pod_commercial'
  WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_EPOD_VERIFIED = 'delivered_with_epod_verified'
  WHEN_TO_INVOICE_OPTION_RECEIVED_BY_CONSIGNEE         = 'received_by_consignee'
  WHEN_TO_INVOICE_OPTION_SERVICE_COMPLETED = 'service_completed'
  
  WHEN_TO_INVOICE_OPTIONS = [WHEN_TO_INVOICE_OPTION_CREATED, WHEN_TO_INVOICE_OPTION_DISPATCHED, WHEN_TO_INVOICE_OPTION_DELIVERED, WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_EPOD, WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_POD, WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_POD_COMMERCIAL]

  ALL_WHEN_TO_INVOICE_OPTIONS = WHEN_TO_INVOICE_OPTIONS + [WHEN_TO_INVOICE_OPTION_RECEIVED_BY_CONSIGNEE, WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_EPOD_VERIFIED]

  WHEN_TO_PROVISION_OPTION_DISPATCHED   = 'dispatched'
  WHEN_TO_PROVISION_OPTION_DELIVERED = 'delivered'
  WHEN_TO_PROVISION_OPTION_NEVER = 'never'
  WHEN_TO_PROVISION_OPTIONS = [WHEN_TO_PROVISION_OPTION_DISPATCHED, WHEN_TO_PROVISION_OPTION_DELIVERED, WHEN_TO_PROVISION_OPTION_NEVER]

  DEFINED_BY_TRUCK = 'truck'
  DEFINED_BY_CONSIGNMENT = 'consignment'
  DEFINED_BY_ATTACHED_VEHICLE = 'attached_vehicle'
  DEFINED_BY_SUPPLEMENTARY_SERVICE = 'supplementary_service'
  DEFINED_BY_OPTIONS = [DEFINED_BY_TRUCK, DEFINED_BY_CONSIGNMENT, DEFINED_BY_ATTACHED_VEHICLE, DEFINED_BY_SUPPLEMENTARY_SERVICE]

  ATTACHMENT_PERIOD  = [BILLING_CYCLE_PERIOD_DAILY]
  FREE_KM_PERIOD     = [BILLING_CYCLE_PERIOD_DAILY]

  CREATED   = 'created'
  SUSPENDED = 'suspended'
  CLOSED    = 'closed'

  ROUND_OFF   = 'O'
  ROUND_UP    = 'U'
  ROUND_DOWN  = 'D'

  BILLING_LOGIC_KM = "Trip km"
  BILLING_LOGIC_WEIGHT = "Trip weight"
  BILLING_LOGIC_TYPE = [BILLING_LOGIC_KM, BILLING_LOGIC_WEIGHT]


  BILLING_LOGIC_KM = 0
  BILLING_LOGIC_WEIGHT = 1
  BILLING_LOGIC_EQUALLY = 3

  BILLING_LOGIC_MODE                = ["Km", "Weight", "Equally", "To Invoice Value"] ###

  # stampable
  audited                       :allow_mass_assignment => true
  has_associated_audits
  belongs_to                    :provided_service_option
  belongs_to                    :internal_order
  belongs_to                    :inherited_from_contract, :class_name => "Contract", :foreign_key => :inherited_from_contract_id
  belongs_to                    :additional_charge_inherited_from_contract, class_name: 'Contract'
  belongs_to                    :customer,        :class_name => 'Company',  :foreign_key => :customer_id
  belongs_to                    :vendor,          :class_name => 'Company',  :foreign_key => :vendor_id
  belongs_to                    :original_customer, :class_name => 'Company',  :foreign_key => :original_shipper_id
  belongs_to                    :creator_company, :class_name => 'Company',  :foreign_key => :creator_company_id
  belongs_to                    :invoice_from,    :class_name => 'Facility', :foreign_key => :invoice_from_id
  belongs_to                    :invoice_to,      :class_name => 'Facility', :foreign_key => :invoice_to_id
  belongs_to                    :lane,            :class_name => 'Lane',     :foreign_key => :lane_id
  belongs_to                    :calendar,        :class_name => 'Calendar', :foreign_key => :calendar_id
  belongs_to                    :pod_destination_facility,    :class_name => 'Facility', :foreign_key => :pod_destination_facility_id
  belongs_to                    :bill_processing_facility,    :class_name => 'Facility', :foreign_key => :bill_processing_facility_id
  belongs_to                    :accounting_facility,    :class_name => 'Facility', :foreign_key => :accounting_facility_id
  has_many                      :customer_lanes,  :class_name => 'Lane',     :foreign_key => :customer_contract_id, :dependent => :destroy
  #this has
  has_many :customer_lane_services,-> { includes(:lane, :provided_service_option) }, 
         class_name: 'LaneService', 
         through: :customer_lanes, 
         source: :lane_services
  has_many                      :rating_rules, dependent: :destroy, inverse_of: :contract
  has_many                      :lane_services,   :through    => :rating_rules
  has_many                      :message_details, :as         => :messageable
  has_many                      :holds, as: :entityable, dependent: :destroy  
  has_many                      :ct_tasks, class_name: "Ct::Task", as: :trackable, dependent: :destroy
  has_many                      :events, :as => :eventable,  :dependent => :destroy
  has_many                      :freight_charge_revisions,   :dependent => :destroy
  has_many                      :revision_request_headers,    as: :entityable,  dependent: :destroy
  has_many                      :contract_distances, dependent: :destroy
  has_many :attachments, as: :attachable, dependent: :destroy, class_name: '::Attachment'
  has_many :inherited_contracts,  :class_name => "Contract", :foreign_key => :inherited_from_contract_id
  accepts_nested_attributes_for :contract_distances, :allow_destroy => true
  accepts_nested_attributes_for :rating_rules,    :reject_if  => Proc.new { |attrs| attrs["fixed_charges_per_unit"].blank? &&
                                                                                    attrs["forward_transportation_charges_per_unit"].blank? &&
                                                                                    attrs["min_charges"].blank? }
  attr_accessor                 :customer_name,   :vendor_name, :service_option, :invoice_from_name, :invoice_to_name, :lane_name, :original_shipper_name
  attr_accessor                 :is_vendor_contract, :is_customer_contract, :is_edit_action, :auto_revise_validation
  validates_presence_of         :name
  validates_presence_of         :start_date,      :end_date
  validates_numericality_of     :credit_days,     :greater_than_or_equal_to => 0, :allow_blank => true
  validates_numericality_of     :free_hours_per_day, :greater_than => 0, :allow_blank => true
  validates_presence_of         :provided_service_option_id, :message => '^Service must be selected'
  validates_presence_of         :vendor_id,       :on => :create, :message => '^Vendor must be selected from auto-suggest',
                                                  :if => Proc.new { |c| c.is_vendor_contract.present? }
  # validates_presence_of         :customer_id,     :on => :create, :message => '^Customer must be selected from auto-suggest',
                                                  # :if => Proc.new { |c| c.is_customer_contract.present? }
  validate                      :vendor_provides_service_option
  validate                      :validate_invoice_from_to
  validate			:validate_internal_order
  validate                      :fuel_effective_date_validation
  validate                      :start_date_end_date_is_within_inherited_contract_validity, if: Proc.new { |c| c.try(:start_date).present? && c.try(:end_date).present? }
  validate                      :start_date_end_date_is_within_internal_order, if: Proc.new { |c| c.internal_order_id.present? && c.start_date.present? && c.end_date.present? }
  validate                      :contract_defined_by_must_be_same, if:Proc.new { |c| c.defined_by.present? }
  validate                      :validate_payment_terms, if: Proc.new {|c| c.changes["payment_terms"].present? && c.payment_terms.present? }
  validate                      :validate_for_freight_inheritance, if: Proc.new { |c| !c.new_record? && c.inherited_from_contract_id.present? }
  validate                      :validate_for_lane_id, if: Proc.new { |c| c.lane_id.nil? && c.lane_name.present?}
  validate                      :validate_for_original_shipper_id, if: Proc.new { |c| c.original_shipper_id.nil? && c.original_shipper_name.present?}
  validate                      :validate_for_inherited_contract_id, if: Proc.new { |c| c.inherited_from_contract_id_changed? }
  validate                      :validate_for_additional_charges_inherited_contract_id, if: Proc.new { |c| c.additional_charge_inherited_from_contract_id_changed? }
  validates_numericality_of     :cost_plus_percentage,     :greater_than_or_equal_to => 0, :if => Proc.new { |x| x.is_cost_plus_model }
  validates_inclusion_of        :when_to_invoice, in: ALL_WHEN_TO_INVOICE_OPTIONS
  validates_inclusion_of        :when_to_provision, in: WHEN_TO_PROVISION_OPTIONS, allow_blank: true
  validates_inclusion_of        :billing_cycle_period, in: BILLING_CYCLE_PERIODS
  validates_inclusion_of        :rounding_logic, in: [ROUND_DOWN, ROUND_UP, ROUND_OFF], allow_blank: true, message: "^Invalid rounding logic"
  validates_inclusion_of        :attached_vehicle_period, in: ATTACHMENT_PERIOD, allow_blank: true, message: "^Invalid Attachment Period"
  validates_inclusion_of        :free_km_period,  in: FREE_KM_PERIOD, allow_blank: true, message: "^Invalid Free Km Period"  
  validates_inclusion_of        :priority, :in => 1..9999, allow_blank: false, message: "^Priority not in the range of 1 to 9999", :if => Proc.new { |c| c.priority = c.priority.presence || 10 }
  validates_numericality_of     :billing_cycle_number_of_invoices_in_the_period,
                                  greater_than_or_equal_to: 1,
                                  less_than_or_equal_to: 30,
                                  if: Proc.new { |c| c.billing_cycle_period == BILLING_CYCLE_PERIOD_MONTHLY }
  validates_inclusion_of        :billing_cycle_starting_day,
                                  in: BILLING_CYCLE_STARTING_DAY.map(&:last),
                                  if: Proc.new { |c| c.billing_cycle_period == BILLING_CYCLE_PERIOD_WEEKLY }
  validates_inclusion_of        :billing_cycle_starting_date,
                                  in: (1..30).to_a,
                                  if: Proc.new { |c| c.billing_cycle_period == BILLING_CYCLE_PERIOD_MONTHLY }
  validates_inclusion_of        :defined_by, in: DEFINED_BY_OPTIONS
  validates_presence_of         :free_km_period, message: "^Invalid Combination of Free Km and Attachment Period", :if => Proc.new { |c| c.attached_vehicle_period == Contract::BILLING_CYCLE_PERIOD_DAILY && c.billing_cycle_period != Contract::BILLING_CYCLE_PERIOD_DAILY }
  
  validates_presence_of         :base_fuel_price ,  :if => :validate_auto_revise_attrs? 
  validates_presence_of         :revision_charge_type, message: "^Charge type can't be blank",  :if => :validate_auto_revise_attrs? && Proc.new { |c| c.automatic_charge_revision_required? }
  validates_presence_of         :increment_slab_value, message: "^Change Slab size can't be blank",  :if => :validate_auto_revise_attrs? && Proc.new { |c| c.automatic_charge_revision_required? }
  validates_presence_of         :rate_per_slab, message: "^Charge increase can't be blank",  :if => :validate_auto_revise_attrs? && Proc.new { |c| c.automatic_charge_revision_required? }  
  validates_presence_of         :average_revision_cycle_period, :if => Proc.new { |c| c.automatic_charge_revision_required? }
  validate                      :validate_revision_charge, if: Proc.new { |c| c.revision_charge_type.present? }
  validate                      :validate_for_billing_logic #, if: Proc.new { |c| (c.original_shipper.nil?)}
  validate                      :validate_customer_id_presence
  before_validation             :set_attributes, :on => :create
  before_create                 :set_taxable_if_blank, :if => Proc.new { |c| c.is_taxable.nil? }
  before_create                 :set_when_to_invoice_for_service_contract, :if => Proc.new { |c| c.provided_service_option&.service_category_type == ServiceCategory::TYPE_SUPPLEMENTARY}
  before_create                 :initialize_permissions
  before_update                 :update_effective_dates
  before_validation             :set_payment_terms, if: Proc.new {|c| c.changes["payment_terms"].present? && c.payment_terms.present? }
  scope  :valid_for_date, lambda { |date| where('(contracts.start_date <= ? and contracts.end_date >= ?) and (suspended_at is null or suspended_at >= ?)', date, date, date) }

  configure_additional_ref       [:customer_id,:vendor_id], 'Contract', {manage_privileges: [:edit_customer_contract, :edit_vendor_contract]}

  acts_as_xapian                :texts => [:name, :provided_service_option_name, :customer_name, :vendor_name, :status, :customer_code, :vendor_code],
                                :terms => [[:vendor_id_to_s, "T", "service_provider"],
                                           [:customer_id_to_s, "C", "customer"]
                                          ]

  include PermissionedEntity
  [:vendor_id, :customer_id].each do |s|
    define_method("#{s}_to_s") { send(s).to_s }
  end

  def self.contracts_for(lane)
    RatingRule.where(lane_service_id: lane.lane_service_ids).includes(:contract).map(&:contract).uniq.compact.select(&:active?)
  end

#-- DPH Recompute for Back Dated Contract Methods -- #
  def dph_recompute_allowed?
    average_revision_cycle_period.present? && automatic_charge_revision_required? && 
    fuel_effective_date.present? && fuel_location_id.present? && rating_rules.select{|c| c.charge_type == self.revision_charge_type}.present?
  end

  def dph_recompute_default_from_date
    [6.months.ago.to_date, self.fuel_effective_date.to_date, self.start_date.to_date].max
  end

  def dph_recompute_default_to_date
    return Date.today unless rating_rules.present? && rating_rules.select{|c| c.charge_type == self.revision_charge_type}.present?
    
    to_date = rating_rules.select{|c| c.charge_type == self.revision_charge_type}.last.start_date 
    to_date = Date.today if to_date.to_date < dph_recompute_default_from_date
    
    to_date.presence || Date.today 
  end
  
  def dph_recompute_for(revision_dates)
    fc = FuelCharge.where(fuel_location_id: fuel_location_id, fuel_type: fuel_type).last
    revision_dates.each do |date|
      fc.record_event_or_revise_contract(self, date)
    end
  end

  def dph_recompute(from_date=nil, to_date=nil, delete_old_revisions=false)
    return unless dph_recompute_allowed? || from_date.present? || rating_rules.present? || to_date.present?
    
    begin
    Contract.transaction do
      from_date = from_date.to_date
      to_date = to_date.to_date
      
      validate_date_for_dph(from_date, to_date)

      revision_dates = dph_recompute_revision_dates(from_date, to_date)    
      return if revision_dates.blank?

      if revision_charge_type == "freight_charge"
        rules = freight_charge_revisions.where(effective_date: (from_date.to_time - 1.days)..(to_date.to_time + 1.days)).where(name: "DPH auto revision")
      else
        rules = rating_rules.where(charge_type: revision_charge_type).where(start_date: (from_date.to_date - 1.days)..(to_date.to_date + 1.days)).where(end_date: (from_date.to_date - 1.days)..(to_date.to_date + 1.days)).all
      end

      if rules.present? && rules.count > 1 && delete_old_revisions == false
        raise ShipxException.new("DPH RatingRule Revision already exists.",self)
      elsif rules.present? && delete_old_revisions == true && revision_charge_type == "freight_charge"
        rules.map{|r| r.delete}
      end
      if SidekiqWorker.is_worker_active?(DphRecomputeForWorker)
        Rails.logger.info("▶ Sidekiq active - queuing DphRecomputeForWorker for #{self.class}(#{self.id})")
      
        DphRecomputeForWorker.perform_async(
          self.class.name,
          self.id,
          revision_dates
        )
      else
        Rails.logger.info("🔁 Sidekiq inactive - falling back to Delayed Job for dph_recompute_for on #{self.class}(#{self.id})")
      
        self.send_later(:dph_recompute_for, revision_dates)
      end
      create_general_event({description: "Re-Revision is Requested for DPH - (Date: #{from_date} to #{to_date})."})
      true
    end
    rescue Exception => e
      errors.clear
      errors.add(:base, e.message)
      false
    end 
  end

  def dph_recompute_revision_dates(from_date, to_date)
    revision_dates = []
    current_date = from_date - 1.days
    
    while(current_date <= to_date)
      date = next_revision_date_for(current_date)
      break if date > to_date
      revision_dates << date
      current_date = date 
    end

    return revision_dates
  end

  def validate_date_for_dph(from_date, to_date)
    raise ShipxException.new("From Date cannot be lesser than Fuel Effective Date",self) if from_date < fuel_effective_date.to_date
    raise ShipxException.new("To Date should be lesser than Today.",self) unless to_date <= Date.today

    diff_days = to_date - from_date

    if diff_days > 31 && average_revision_cycle_period == "DAILY"
       raise ShipxException.new("Recompute DPH for Daily is allowed for 1 Month. ",self) 
    elsif diff_days > 183 && average_revision_cycle_period == "WEEKLY"
       raise ShipxException.new("Recompute DPH for Weekly is allowed for 26 Weeks. ",self) 
    elsif diff_days > 366
       raise ShipxException.new("Recompute DPH is allowed for 24 Revisions.",self) 
    end
  end
#-------DPH Recompute Ends------#

  def migrate_permissions
    initialize_permissions 
    if (request_id.present?) # RFP 
      mediator_id = rating_rules.try(:first).try(:response).try(:mediator_id)
      if mediator_id.present?
        add_participant(mediator_id,ANY_FACILITY,MANAGE,COMPANY_MEDIATOR) 
        customer_lanes.each do |contract_lane| 
          contract_lane.add_participant(mediator_id,ANY_FACILITY,READ_WRITE,COMPANY_MEDIATOR) 
        end
      end
    end
    save!
  end

  def set_when_to_invoice_for_service_contract
    self.when_to_invoice = WHEN_TO_INVOICE_OPTION_DELIVERED
  end

  def initialize_permissions
    add_participant(self.customer_id,ANY_FACILITY,request_id.present? ? MANAGE : (MANAGE|ADD_CHILDREN), COMPANY_CUSTOMER )  if self.customer_id.present?
    add_participant(self.creator_company_id,ANY_FACILITY,request_id.present? ?  MANAGE : (MANAGE | ADD_CHILDREN) ,COMPANY_CREATOR) if self.creator_company_id.present?
    add_participant(self.vendor_id,ANY_FACILITY,request_id.present? ? MANAGE : (MANAGE|ADD_CHILDREN), COMPANY_VENDOR) if self.vendor_id.present?
  end

  def is_for_full_load?
    @is_for_full_load ||= (provided_service_option.try(:is_full_load_service?))
  end

  def is_for_partial_load?
    @is_for_partial_load ||= !is_for_full_load?
  end

  def is_for_supplementary_service?
    @is_for_supplementary_service ||= (provided_service_option&.service_category_type == ServiceCategory::TYPE_SUPPLEMENTARY)
  end

  def possible_lane_service_list(contract_type=GENERAL_CONTRACT,lane_name,limit)
    lane_services = case contract_type
                    when VENDOR then vendor_contract_lane_services(lane_name,limit)
                    when CUSTOMER then customer_contract_lane_services(lane_name,limit)
                    when MEDIATOR then mediator_contract_lane_services(lane_name,limit)
                    else general_contract_lane_services(lane_name,limit)
                    end
  end
  def vendor_lane_services(lane_name,limit)
    vendor.lane_services.where(service_option_id: service_option_id).where("coordinate_pairs.is_contract_lane = ? AND coordinate_pairs.name like (?)",true,"%#{lane_name}%").limit(limit)
  end
  def vendor_contract_lane_services(lane_name,limit)
      customer.lane_services.where(service_option_id: service_option_id).where("coordinate_pairs.is_contract_lane = ? AND coordinate_pairs.name like (?)",true,"%#{lane_name}%").limit(limit)+vendor_lane_services(lane_name,limit)
  end
  
  def customer_contract_lane_services(lane_name,limit)
    customer_lane_services.where(service_option_id: service_option_id).where("coordinate_pairs.name like (?)","%#{lane_name}%").limit(limit) +
    vendor_lane_services(lane_name,limit)
  end

  def general_contract_lane_services(lane_name,limit)
    vendor_lane_services(lane_name,limit)
  end

  def mediator_contract_lane_services(lane_name,limit)
    customer_contract_lane_services(lane_name,limit)
  end

  def serviced_truck_category_list
    vendor.serviced_truck_category_list_for(customer)
  end

  def service_option_id
    provided_service_option.try(:service_option_id)
  end

  def provided_service_option_name
    provided_service_option.try(:name)
  end

  def mediator_id 
    company_with_role(COMPANY_MEDIATOR)
  end

  def build_customer_lane
    lane = self.customer_lanes.build(is_contract_lane: true)
    lane.lane_services.build(:provided_service_option_id => provided_service_option_id,
                             :service_option_id => provided_service_option.service_option_id)
    lane
  end

  def hub_and_facility_list
    Hub.list(vendor.country_codes) +
      [["----#{vendor.try(:name)} Branches----", nil]]   + vendor.branch_list +
      [["----#{customer.try(:name)} Branches----", nil]] + customer.branch_list
  end

  def customer_and_vendor_branch_list
    customer.branch_list(false) + [['---------', nil]] + vendor.branch_list(false)
  end

  def is_in_time_range?(input_date)
    start_date <= input_date && input_date <= end_date
  end

  def lanes_for_which_rating_rules_is_defined
    uniq_lane_services.map { |ls| ls.lane }.uniq
  end

  def uniq_lane_services
    @uniq_lane_services ||= lane_services.uniq
  end

  def vendor_and_customer_ids
    customer_id.blank? ? [vendor_id] : [vendor_id, customer_id]
  end

  def vendor_provides_service_option
    if vendor_id.present? && provided_service_option_id.present?
      unless (vendor.provided_service_options.include?(provided_service_option) && provided_service_option&.service_category_type == ServiceCategory::TYPE_TRANSPORTATION ) || (vendor.provided_supplementary_service_options.include?(provided_service_option) && provided_service_option&.service_category_type == ServiceCategory::TYPE_SUPPLEMENTARY)
        errors.add(:base, 'Vendor does not provide this service.')
      end
    end
  end

  def rating_rules_for(charge_type)
    charge_type.present? ? rating_rules.where(:charge_type => charge_type).
                                             order('product_category_id DESC, facility_category_id DESC, id').all : []
  end

  def display_rating_rules(page=1)
    comparison_date = end_date.to_date > Date.today ? Date.today : end_date.to_date
    rating_rules.where(charge_type: RatingRule::FREIGHT_CHARGE).
      where("start_date <= ? AND end_date >= ?", comparison_date, comparison_date).
      order('product_category_id DESC, facility_category_id DESC, id').
      paginate(page: page, per_page: 30)
  end

  def additional_rating_rules(page=1)
    ret_array = []
    comparison_date = (end_date.blank? || end_date.to_date > Date.today) ? Date.today : end_date.to_date
    additional_charge_types.each do |charge_type|
      ret_array.push(*rating_rules_for(charge_type))
    end
    ret_array.select{|rr| (rr.start_date.blank? || rr.start_date <= comparison_date) && (rr.end_date.blank? || rr.end_date >= comparison_date)}.paginate(page: page, per_page: 30)
  end

  def is_defined_for_consignment
    !is_for_full_load? || defined_by == DEFINED_BY_CONSIGNMENT
  end

  def is_selectable?(rateable_obj, criteria='product_categories', selectable_rules={})
    selectable_rules = selectable_freight_rules(rateable_obj, criteria) if selectable_rules.blank?
    selectable_prod_categories = selectable_rules.map(&:first)
    # elem looks like this [pcid, rules]
    
    (criteria == 'default_prouduct_category') ?  selectable_prod_categories.include?(nil) : 
                              (rateable_obj.product_category_ids - selectable_prod_categories).blank?
  end

  def selectable_freight_rules(rateable_obj, criteria='product_categories')
    return [] if rateable_obj.blank?
    return [] unless selectable_by_contract_lane?(rateable_obj)
    product_category_ids = (criteria == 'product_categories') ? rateable_obj.product_category_ids : [nil]
    facility_category_id = rateable_obj.destination_facility_category_id
    transaction_date = rateable_obj.respond_to?(:transaction_date) && rateable_obj.transaction_date || Time.current
    rating_category = rateable_obj.rating_category if rateable_obj.respond_to?(:rating_category)
    all_rules = freight_rules_for(product_category_ids, facility_category_id, rateable_obj.truck_category_id, transaction_date, rating_category, rateable_obj)
    all_rules = all_rules.select(&:can_be_split_by_product_category?) if product_category_ids.size > 1
    selected_rule_hash = all_rules.group_by(&:product_category_id)
    return [] if (product_category_ids - selected_rule_hash.keys).present?
    product_category_ids.map do |pcid|
      rules = selected_rule_hash[pcid]
      #old code is working 
      #rules = RatingRule.where(id: rules).preload(:contract, :serviced_truck_category, lane: [{origin_coordinate: :coordinatable}, {destination_coordinate: :coordinatable}, :lane_addnl_attrs]).all
      #new code #added association
      rules = RatingRule.where(id: rules).preload(:contract, :serviced_truck_category, :lane_service, lane: [{origin_coordinate: :coordinatable}, {destination_coordinate: :coordinatable}, :lane_addnl_attrs]).all
      #rules = RatingRule.where(id: rules).preload(:contract, :serviced_truck_category, lane: [{origin_coordinate: :coordinatable}, {destination_coordinate: :coordinatable}, :lane_addnl_attrs]).joins(:contract, :serviced_truck_category, lane: [:origin_coordinate, :destination_coordinate, :lane_addnl_attrs]).all
      rules = rules.select { |r| r.is_selectable?(rateable_obj, RatingRule::FREIGHT_CHARGE, pcid) }
      return [] if rules.size < 1 # exit if no rule for any one of prod category

      #basic sort by lane priority
      rules = rules.sort_by { |a| a.lane.try(:lane_priority).to_s }

      # if the lane match, try that first
      rules = rules.select { |a| a.lane_id_matches?(rateable_obj) } + rules.select { |a| !a.lane_id_matches?(rateable_obj) }

      # the rules having facility_category should be considered first
      rules = rules.select { |a| a.facility_category_id.present? } + rules.select { |a| !a.facility_category_id.present? } if facility_category_id.present?

      rules = rules.select { |a| a.rating_category.present? } + rules.select { |a| a.rating_category.blank? } if rating_category.present?

      [pcid, rules]
    end
  end

  def selectable_by_contract_lane?(rateable_obj)
    lane.blank? || 
      !rateable_obj.respond_to?(:arc) || 
      !rateable_obj.respond_to?(:origin_data_for_lane_matching) || 
      !rateable_obj.respond_to?(:destination_data_for_lane_matching) ||
      lane.is_selectable?(rateable_obj.arc, rateable_obj.origin_data_for_lane_matching, rateable_obj.destination_data_for_lane_matching)
  end

  def freight_rules_for(product_category_ids, facility_category_id, truck_category_id, transaction_date, rating_category, rateable_obj=nil)
    contract = inherited_from_contract.presence || self
    return [] unless contract.present?
    query = contract.rating_rules.where(charge_type: RatingRule::FREIGHT_CHARGE)
    query = query.valid_for_date(transaction_date.to_date) if transaction_date.present?

    if product_category_ids.present?
      query = query.where(product_category_id: product_category_ids)
    else
      query = query.where(product_category_id: nil)
    end

    if facility_category_id.present?
      query = query.where(facility_category_id: [facility_category_id, nil]) 
    else
      query = query.where(facility_category_id: nil) 
    end

    query = query.where(rating_category: [rating_category.presence, nil, ""].uniq)

    if contract.is_defined_for_consignment
      query = query.where(serviced_truck_category_id: nil)
    elsif truck_category_id.present?
      query = query.where(serviced_truck_category_id: contract.serviced_truck_category_ids_for(truck_category_id))
    end

    query = add_origin_destination_filter(query, rateable_obj) if rateable_obj.present?

    query.all
  end

  def add_origin_destination_filter(query, rateable_obj)
    return query if rateable_obj.blank? || rate_by_heaviest_load?
    origin_data = rateable_obj.origin_data_for_lane_matching.presence || {}
    destination_data = rateable_obj.destination_data_for_lane_matching.presence || {}
    return query if origin_data[:lane_id_for_rating].present? || destination_data[:lane_id_for_rating].present?

    orig_city, orig_state = origin_data.values_at(:city, :state)
    dest_city, dest_state = destination_data.values_at(:city, :state)
    if [orig_city, orig_state, dest_city, dest_state].any?(&:present?)
      query = query.eager_load(:lane)
      query = query.where(coordinate_pairs: {origin_city: [orig_city, "", nil]}) if orig_city.present?
      query = query.where(coordinate_pairs: {origin_state: [orig_state, "", nil]}) if orig_state.present?
      query = query.where(coordinate_pairs: {destination_city: [dest_city, "", nil]}) if dest_city.present?
      query = query.where(coordinate_pairs: {destination_state: [dest_state, "", nil]}) if dest_state.present?
    end
    query
  end

  def serviced_truck_category_ids_for(truck_category_id)
    #old code
    # vendor.serviced_truck_categories.where(truck_category_id: truck_category_id).select(:id).map(&:id)

    vendor.serviced_truck_categories.where(truck_category_id: truck_category_id).pluck(:id)
  end

  def rate(rateable_obj, criteria='product_categories', selectable_rules={})
    product_category_ids = rateable_obj.product_category_ids || []
    return [nil, nil] if criteria == 'product_categories' && product_category_ids.compact.size == 0

    base_charge, rules_and_contents_map = nil, ActiveSupport::OrderedHash.new
    selectable_rules = selectable_freight_rules(rateable_obj, criteria) if selectable_rules.blank?
    remaining_contents  = rateable_obj.contents
    rated_contents = []

    selectable_rules.each do |product_category_id, rules|
      rules.each do |rule|
        begin
          c, rateable_contents = rule.rate(rateable_obj, product_category_id, criteria, nil, rated_contents)
          if c.present?
            base_charge = base_charge.to_f + c
            rules_and_contents_map[rule] = {RATEABLE_CHARGE => c, RATEABLE_CONTENTS => rateable_contents}
            rated_contents += rateable_contents
            remaining_contents = remaining_contents - rateable_contents
            break if remaining_contents.blank?  # break from rule.each
          end
        rescue Exception => e
          logger.info "######### Exception #{e.inspect} rating_rule_id: #{rule.id} could not rate #{self.class.name} #{self.id}, skipping.."
        end
      end
      break if remaining_contents.blank?
    end

    if remaining_contents.present?
      # we could not rate all contents. skip the contract
      logger.info "######### #{self.id}: #{self.name} could not rate #{rateable_obj.class.name} #{rateable_obj.id} #{remaining_contents.map(&:product_name).join(",")}"
      base_charge, rules_and_contents_map = nil, ActiveSupport::OrderedHash.new
    end

    [base_charge, rules_and_contents_map] 
  end

  def additional_charge_types
    return @additional_charge_types if @additional_charge_types.present?
    super_set = []
    minimum_charges = []
    if defined_by_attached_vehicle?
      super_set = RatingRule.charge_types_for_tag(RatingRule::RATING_TAG_AVO)
    elsif defined_by_supplementary_service?
      super_set = RatingRule.charge_types_for_tag(RatingRule::RATING_TAG_SO)
    else
      charges = RatingRule.charges_for_tag(RatingRule::RATING_TAG_LR, include_minimum: true)
      minimum_charges = charges.select{ |type, details| details[:tags].include?(RatingRule::RATING_TAG_MINIMUM) }.keys
      super_set = charges.keys - minimum_charges
    end
    subscribed = shipx_customer.try(:subscribed_charge_types_for, provided_service_option.try(:provided_service))
    @additional_charge_types = (subscribed.present? ? super_set & subscribed : super_set) + minimum_charges
  end

   def find_service_item(str, is_vendor_contract)
    return unless self.defined_by_supplementary_service?
    if is_vendor_contract
      _service_id = self.provided_service&.service&.id
      overriden_provided_service = self.customer&.all_provided_services&.find_by_service_id(_service_id) if self.customer.present? && _service_id.present?
      @service_items = overriden_provided_service&.service_items if overriden_provided_service.present?
    else
      @service_items =  self.provided_service&.service_items
    end
    @service_items = @service_items.where(active: true).where('name = ? or display_name = ?', str, str)
    @service_items.last
  end

  def additional_charge_types_list
    additional_charge_types.map { |ct| [ChargeHelperMethods.display_description(ct), ct] }
  end

# TODO: delete
  def allowed_additional_charge_types
    if is_for_full_load?
      if defined_by.eql?(DEFINED_BY_ATTACHED_VEHICLE)
        attached_vehicle_additional_charge_types
      else
        (ftl_additional_charge_types + attached_vehicle_additional_charge_types).uniq
      end
    else
      (ltl_additional_charge_types + attached_vehicle_additional_charge_types).uniq
    end
  end

  def allowed_additional_charge_types_list
    allowed_additional_charge_types.map { |ct| [ChargeHelperMethods.display_description(ct), ct] }
  end

  def self.ftl_additional_charge_type_list
    @ftl_additional_charge_types = []
    @ftl_additional_charge_types << TransportOrder::LOADING_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::UNLOADING_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::ROAD_LR_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::FOHV_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::ROV_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::PICKUP_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::HANDLING_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::MAMOOL_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::BROKERAGE_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::MISCELLANEOUS_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::SHIPMENT_MINIMUM_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::DELIVERY_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::ODA_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::DACC_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::DETENTION_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::TOLL_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::FUEL_SURCHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::GREEN_TAX_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::ADDITIONAL_STOP_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::HSD_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::FOOD_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::R_AND_M_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::ENROUTE_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::PARKING_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::UNION_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::HEAD_LOAD_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::LOADING_CHARGE_EQUIPMENT[:description]
    @ftl_additional_charge_types << TransportOrder::INSURANCE_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::COD_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::POD_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::DEMURRAGE_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::HALTING_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::LATE_DELIVERY_CHARGE[:description]
    @ftl_additional_charge_types << TransportOrder::MANAGEMENT_FEE[:description]
    @ftl_additional_charge_types << TransportOrder::DRIVER_CHARGE[:description]
    @ftl_additional_charge_types += RatingRule.penalties
    @ftl_additional_charge_types
  end

  def ftl_additional_charge_types
    return @ftl_additional_charge_types if @ftl_additional_charge_types
    self.class.ftl_additional_charge_type_list
  end

  def self.ltl_additional_charge_type_list
    @ltl_additional_charge_types = []
    @ltl_additional_charge_types << TransportOrder::ROAD_LR_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::COD_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::TO_PAY_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::FOHV_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::ROV_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::LOADING_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::UNLOADING_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::PICKUP_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::HANDLING_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::MAMOOL_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::MISCELLANEOUS_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::SHIPMENT_MINIMUM_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::ODA_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::DACC_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::FUEL_SURCHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::GREEN_TAX_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::HSD_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::FOOD_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::R_AND_M_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::ENROUTE_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::PARKING_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::DELIVERY_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::INSURANCE_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::POD_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::DEMURRAGE_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::HALTING_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::LATE_DELIVERY_CHARGE[:description]
    @ltl_additional_charge_types << TransportOrder::MANAGEMENT_FEE[:description]
    @ltl_additional_charge_types << TransportOrder::DRIVER_CHARGE[:description]
    @ltl_additional_charge_types += RatingRule.penalties
    @ltl_additional_charge_types
  end

  def ltl_additional_charge_types
    return @ltl_additional_charge_types if @ltl_additional_charge_types
    self.class.ltl_additional_charge_type_list
  end
# end delete

  def invoice_minimum_charges
    return [] unless customer_id? && vendor_id?
    vendor.invoice_minimum_charges_for(customer_id)
  end

  def active?
    created? && start_date <= Date.current && end_date >= Date.current
  end

  def customer_name
    customer_id.present? ? customer.try(:name) : "ALL"
  end

  def customer_code
    customer&.code
  end

  def vendor_name
    vendor.try(:name)
  end

  def vendor_code
    vendor&.code
  end

  def invoice_from_name
    invoice_from.try(:full_name)
  end

  def invoice_to_name
    invoice_to.try(:full_name)
  end

  def hold_indicator
    title=[]
    title.push('To Facility is in Hold') if (invoice_to.presence || customer.try(:primary_facility)).try(:is_commercial_hold?)
    title.push('From Facility is in Hold') if (invoice_from.presence || vendor.try(:primary_facility)).try(:is_commercial_hold?)
    title.join(' ,')
  end

  def customer_contract_sub_type
    customer_id.present? ? CUSTOMER : GENERAL_CONTRACT
  end

  def event_satisfies_when_to_invoice(trigger_state)
    
    #Logic to cover special cases. when-to-invoice could be an option that is not part  of WHEN_TO_INVOICE_OPTIONS (e.g: POD Verified)
    #TransportOrder#invoicing_condition_reached? expected to check special cases.
    #But invoicing_condition_reached? can skip the check in some cases(e.g: pod_applicable? is false). 
    #In those cases, we check if transport-ordre is DELIVERED (since all special cases are post delivery)

    return false unless WHEN_TO_INVOICE_OPTIONS.include?(trigger_state)
    comparison_state = WHEN_TO_INVOICE_OPTIONS.include?(when_to_invoice) ? when_to_invoice : WHEN_TO_INVOICE_OPTION_DELIVERED
    WHEN_TO_INVOICE_OPTIONS.index(trigger_state) >= WHEN_TO_INVOICE_OPTIONS.index(comparison_state)
  end

  def invoice_duration_dates_per_billing_cycle(service_date=Date.current)
    case billing_cycle_period
    when BILLING_CYCLE_PERIOD_DAILY, BILLING_CYCLE_PERIOD_NEVER, BILLING_CYCLE_PERIOD_SINGLE
      [service_date, service_date]
    when BILLING_CYCLE_PERIOD_MONTHLY
      start_days = []
      billing_cycle_number_of_invoices_in_the_period.times { |cycle|
        start_days << billing_cycle_starting_date + (cycle * 30.0 / billing_cycle_number_of_invoices_in_the_period).floor
      }
      starting_date = loop {
        break service_date if start_days.include?(service_date.day)
        service_date -= 1.day
      }
      ending_date = loop {
        service_date += 1.day
        break service_date if start_days.include?(service_date.day)
      }
      [starting_date, ending_date - 1.day]
    when BILLING_CYCLE_PERIOD_WEEKLY
      loop {
        break [service_date, service_date + 6.day] if billing_cycle_starting_day == service_date.wday
        service_date -= 1.day
      }
    end
  end

  def billing_cycle_description
    case billing_cycle_period
    when BILLING_CYCLE_PERIOD_NEVER
      "Never"
    when BILLING_CYCLE_PERIOD_DAILY
      "Daily"
    when BILLING_CYCLE_PERIOD_SINGLE
      "Single"
    when BILLING_CYCLE_PERIOD_WEEKLY
      "Weekly every #{BILLING_CYCLE_STARTING_DAY.detect { |d| d.last == billing_cycle_starting_day }.first}"
    when BILLING_CYCLE_PERIOD_MONTHLY
      "#{billing_cycle_number_of_invoices_in_the_period} per month starting on #{billing_cycle_starting_date}"
    end
  end

  def configured_additional_charge_types
    rating_rules.select('distinct charge_type').where('charge_type not in (?)', [RatingRule::FREIGHT_CHARGE, RatingRule::SHIPMENT_MINIMUM_CHARGE]).map(&:charge_type)
  end

  def days_between_invoices
    case billing_cycle_period
    when BILLING_CYCLE_PERIOD_DAILY, BILLING_CYCLE_PERIOD_NEVER, BILLING_CYCLE_PERIOD_SINGLE
      nil
    when BILLING_CYCLE_PERIOD_MONTHLY
      (30.0 / billing_cycle_number_of_invoices_in_the_period).floor
    when BILLING_CYCLE_PERIOD_WEEKLY
      (7.0 / billing_cycle_number_of_invoices_in_the_period).floor
    end
  end

  def set_auto_revision_attrs(attrs)
      Contract.shipx_transaction do
        self.update_attributes!(attrs)
      end
  end

  def set_fuel_charges(attrs, user=nil, task_id=nil)
    attrs['set_by_fuel'] = true
    if attrs['revision_unit'] == 'Percentage'
      attrs['upper_rate_revision_point'] = (attrs['base_fuel_price'].to_f + (attrs['base_fuel_price'].to_f/100)*(attrs['upper_rate_revision_val'].to_f))
      attrs['lower_rate_revision_point'] = (attrs['base_fuel_price'].to_f - (attrs['base_fuel_price'].to_f/100)*(attrs['lower_rate_revision_val'].to_f))
    else  
      attrs['upper_rate_revision_point'] = attrs['base_fuel_price'].to_f + attrs['upper_rate_revision_val'].to_f
      attrs['lower_rate_revision_point'] = attrs['base_fuel_price'].to_f - attrs['lower_rate_revision_val'].to_f
    end
    Contract.shipx_transaction do
      self.assign_attributes(attrs)
      task = Ct::Task.find_by_id(task_id)
      _desc = "Fuel Price revision Approved"
      if task.present?
        task.close!(nil, nil, "Revisied by #{user.try(:name)}", "approved")
        _desc += " (From #{base_fuel_price_change.try(:first).to_f} to #{base_fuel_price_change.try(:last).to_f} which request on #{Request.formatted_date2(task.created_at)})"
      end
      self.create_general_event({description: _desc}, user)
      save!
    end

  end

  def reject_fuel_revision(attrs, user, revision_request_header=nil, task=nil)
    Contract.transaction do
      _desc = "Fuel Price revision Cancelled"
      _desc += " (#{attrs[:notes]})" if attrs[:notes].present?
      revision_request_header.update_attributes!(active:false, approver_notes: notes) if revision_request_header.present?
      if task.present?
        task.close!(nil, nil, "Cancelled by #{user.try(:name)} (#{attrs[:notes]})", "rejected")
        _desc += " which request on #{Request.formatted_date2(task.created_at)}"
      end
      self.create_general_event({description: _desc}, user)
    end
  end

  def create_general_event(attrs, user=nil, event_type=Event::GENERAL)
    emr_id = EventMasterRecord.find_by_entity_type_and_name(self.class.name, event_type).try(:id)
    return false if emr_id.blank?
    self.events.create!(:creator_id => user.try(:id),
                        :event_type => event_type,
                        :event_master_record_id => emr_id,
                        :occurred_at => attrs[:occurred_at].presence || Time.now,
                        :reported_by => attrs[:reported_by].presence || user.try(:name),
                        :event_location => attrs[:event_location].presence || user.try(:facility).try(:full_name),
                        :description => attrs[:description])
  end

  def revision_request_header
    revision_request_headers.where(active: true).first
  end

  def update_effective_dates
    if self.changes['start_date'].present?
      old_start_date = self.changes['start_date'].first
      self.rating_rules.where(start_date: old_start_date).update_all(:start_date => self.start_date)
    end
    if self.changes['end_date'].present?
      old_end_date = self.changes['end_date'].first
      self.rating_rules.where(end_date: old_end_date).update_all(:end_date => self.end_date)
    end
  end

  def invoicing_required?
    billing_cycle_period.present? && 
      !billing_cycle_period.eql?(Contract::BILLING_CYCLE_PERIOD_NEVER)
  end

  def service
    provided_service_option.try(:service)
  end

  def provided_service
    provided_service_option.try(:provided_service)
  end

  def set_taxable_if_blank
    return true unless self.is_taxable.nil?
    self.is_taxable = (service.service_tax? || service.service_gst?) && !provided_service.service_tax_exempt? &&
                      (customer.blank? || customer.vendor_relationships.where(vendor_id: vendor_id, always_bill_with_service_tax: true).present?)
    true
  end

  def freight_revision_charge_for(charge=0.0, charges_application_date=Time.now, units=nil)
    revisions = freight_charge_revisions.where("effective_date <= ?", charges_application_date.try(:end_of_day)).order('effective_date')
    return charge if revisions.blank?
    if can_accumulate_revision?
      revisions.each{ |_rev| charge = _rev.charge_for(charge, units)}
    else
      charge = revisions.last.charge_for(charge, units)
    end
    charge
  end

  def customer_facilities(event=nil)
    [[invoice_to], [invoice_to], [customer&.primary_facility], [event.try(:event_location_facility_for, [customer_id])]]
  end

  def service_provider_facilities(event=nil)
    [[invoice_from], [invoice_from], [vendor&.primary_facility], [event.try(:event_location_facility_for, [vendor_id])]]
  end

  def own_and_associated_audits
    Audited.audit_class.unscoped.where('(auditable_type = :type AND auditable_id = :id) OR (associated_type = :type AND associated_id = :id)', type: self.class.name, id: id).preload(:auditable).order("id desc")
  end

  def sms_xml(event=nil)
    procs = Array.new.tap do |a|
      a.push Proc.new { |op, rec| op[:builder].tag!('service-name', rec.service.try(:name)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('start-date', TranstechHelper.notify_date(rec.start_date)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('end-date', TranstechHelper.notify_date(rec.end_date)) }
    end
    methods = [:name, :vendor_name, :customer_name, :provided_service_option_name]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def shipx_message_xml(event=nil)
    procs = Array.new.tap do |a|
      a.push Proc.new { |op, rec| op[:builder].tag!('service-name', rec.service.try(:name)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('start-date', TranstechHelper.notify_date(rec.start_date)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('end-date', TranstechHelper.notify_date(rec.end_date)) }
    end
    methods = [:name, :vendor_name, :customer_name, :provided_service_option_name]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def email_xml(event=nil)
    procs = Array.new.tap do |a|
      a.push Proc.new { |op, rec| op[:builder].tag!('service-name', rec.service.try(:name)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('start-date', TranstechHelper.notify_date(rec.start_date)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('end-date', TranstechHelper.notify_date(rec.end_date)) }
    end
    methods = [:name, :vendor_name, :customer_name, :provided_service_option_name]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  # def fuel_location
  #   CategoryCode.find_by_id(fuel_location_id)
  # end

  def fuel_location
    fuel_location_type == FuelLocation::FUEL_LOCATION_MULTIPLE ?  FuelLocation.find_by_id(fuel_location_id) 
                          : CategoryCode.find_by_id(fuel_location_id)
  end

  def get_fuel_location_names
    fuel_location_type == FuelLocation::FUEL_LOCATION_MULTIPLE ?  FuelLocation.find_by_id(fuel_location_id).fuel_location_details.map { |fld| fld.location_name}.uniq.map(&:inspect).join(', ').delete('"') : nil                                    
  end

  def fuel_charge_alerts(task=nil)
    return nil if fuel_location.blank? || !set_by_fuel
    starting_fuel_date = [[task.try(:created_at), (fuel_effective_date.presence || Time.now - 3.months)].compact.min, Time.now - 3.months].compact.max
    FuelCharge.where(fuel_location_id: fuel_location_id).where("recorded_date >= ?", starting_fuel_date.beginning_of_day).order('recorded_date ASC')
  end

  def created?
    self.status == CREATED
  end

  def closed?
    self.status == CLOSED
  end

  def suspended?
    self.status == SUSPENDED
  end

  def contract_distances_hash
    _contract_distances = {}
    contract_distances.sort_by(&:sequence).each do |cd|
      _contract_distances[cd.name] = cd.added_percentage
    end
    return _contract_distances
  end

  def invoiced_when_received_by_consignee?
    when_to_invoice == WHEN_TO_INVOICE_OPTION_RECEIVED_BY_CONSIGNEE
  end

  def invoiced_when_epod_verified?
    when_to_invoice == WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_EPOD_VERIFIED
  end

  def attached_vehicle_attachment_period
    return "" if billing_cycle_period == BILLING_CYCLE_PERIOD_NEVER
    period = attached_vehicle_period.presence || billing_cycle_period
    period.humanize
  end

  def attached_vehicle_free_km_period
    return "" if billing_cycle_period == BILLING_CYCLE_PERIOD_NEVER
    period = free_km_period.presence || attached_vehicle_period.presence || billing_cycle_period
    period.humanize
  end

  def is_defined_by_attached_vehicle?
    self.defined_by == DEFINED_BY_ATTACHED_VEHICLE
  end

  def defined_by_supplementary_service?
    self.defined_by == DEFINED_BY_SUPPLEMENTARY_SERVICE
  end

  def daily_attached_vehicle?
    is_defined_by_attached_vehicle? && (billing_cycle_period == BILLING_CYCLE_PERIOD_DAILY || attached_vehicle_period == BILLING_CYCLE_PERIOD_DAILY)
  end

  def defined_by_consignment?
    defined_by == Contract::DEFINED_BY_CONSIGNMENT
  end

  def defined_by_truck?
    defined_by == Contract::DEFINED_BY_TRUCK
  end

  def defined_by_attached_vehicle?
    defined_by == Contract::DEFINED_BY_ATTACHED_VEHICLE
  end

  def shipx_customer
    @shipx_customer ||= (customer.try(:shipx_customer?) && customer).presence ||
                         (vendor.try(:shipx_customer?) && vendor).presence ||
                         customer.try(:shipx_customer).presence ||
                         vendor.try(:shipx_customer).presence ||
                         customer.presence || vendor.presence
    @shipx_customer
  end

  def shipx_customer_id
    shipx_customer.try(:id)
  end
  
  def rate_by_heaviest_load?
    (defined_by_consignment? || defined_by_truck?) &&
        read_attribute(:rate_by_heaviest_load).present?
  end

  def create_invoice_from_contract(attrs)
    Invoice.transaction do
      _find_attrs = {
                   vendor_id: attrs[:vendor_id],
                   customer_id: attrs[:customer_id],
                   shipper_id: attrs[:customer_id],
                   vendor_facility_id: attrs[:vendor_facility_id],
                   customer_facility_id: attrs[:customer_facility_id],
                   customer_ref_number: attrs[:customer_ref_number],
                   number: attrs[:number],
                   is_shipx_generated_invoice: attrs[:is_shipx_generated_invoice]
                 }
       invoice_to_facility = Facility.where(id: attrs[:customer_facility_id]).last
       invoice_from_facility = Facility.where(id: attrs[:vendor_facility_id]).last
      invoice_starting_date = Date.current
      invoice_ending_date = attrs[:invoice_date].presence || Date.current
      _addl_find_attrs = {}
      _addl_find_attrs[:billing_cycle_code] = "#{self.billing_cycle_period}_#{invoice_starting_date}_#{invoice_ending_date}"
      _addl_find_attrs[:invoice_date] = attrs[:invoice_date].presence || invoice_ending_date.try(:to_time).try(:localtime)
      _addl_find_attrs[:due_date] = due_date_for_invoice(_addl_find_attrs[:invoice_date])
      _addl_find_attrs[:print_group] = self.try(:invoice_print_group)
      _addl_find_attrs[:maker] = Invoice::MAKER_MANUAL
      _addl_find_attrs[:customer_gst_number] = invoice_to_facility.try(:gst_no)
      _addl_find_attrs[:vendor_gst_number] = invoice_from_facility.try(:gst_no)
      _addl_find_attrs[:contract_id] = id
      _addl_find_attrs[:payment_terms] = payment_terms.presence || invoice_to_facility.try(:payment_terms).presence || invoice_from_facility.try(:payment_terms)
      _build_attrs = _find_attrs.merge(_addl_find_attrs)
       Invoice.new(_build_attrs)
    end
  end

  def due_date_for_invoice(invoice_date=invoice_ending_date)
    invoice_date.to_date + actual_credit_days
  end

  def payment_terms_credit_days
    return nil unless payment_terms.present?
    category_name = payment_terms
    cc = CategoryCode.code_objects_for_name(category_name, CategoryCode::PAYMENT_TERMS, shipx_customer_id).last
    cc&.reference_1.to_i if cc.present? && cc.reference_1.present?
  end

  def actual_credit_days
    @actual_credit_days ||= payment_terms_credit_days.presence || credit_days.to_i
  end

  def customer_gst_number
    invoice_to&.gst_no
  end

  def actual_weight_per_cft
    return  inherited_from_contract.weight_per_cft if inherited_from_contract.present?
    return  weight_per_cft
  end

  def original_customer
    Company.find_by_id(original_shipper_id)
  end

  def original_customer_group
    CompanyGroup.find original_shipper_group_id
  end

  def requires_fuel_revision?(current_price)
    current_price.present? && (current_price.to_f > upper_rate_revision_point.to_f || current_price.to_f < lower_rate_revision_point.to_f)
  end

  def revise_charge_for_fuel(avg_curr_price, for_date=nil)
    Contract.transaction do
      return unless base_fuel_price.present? && avg_curr_price.present? && revision_charge_type.present?
      return unless rate_per_slab.present?

      new_charge = 0 
      if requires_fuel_revision?(avg_curr_price)
        no_of_slab_changes = get_no_of_slab_changes(avg_curr_price)
        return unless no_of_slab_changes.present?
    
        new_charge = no_of_slab_changes.to_f * rate_per_slab.to_f
        new_charge = 0 if new_charge < 0
      end
  
      if revision_charge_type != RatingRule::FREIGHT_CHARGE
        revise_additional_charge(revision_charge_type, new_charge, for_date)
      else
        revise_freight_charge(new_charge, for_date)
      end
      _date = for_date.presence&.to_date || next_revision_date.presence&.to_date
      create_general_event({description: "Fuel Price: #{avg_curr_price.to_f.round(2)} Date: #{_date} New rate: #{new_charge}. Revising contract (Automatic Revision)"})
    end
  end

  def revise_additional_charge(charge_type, new_charge, for_date=nil)
    for_date = for_date.respond_to?(:to_date) ? for_date.to_date : next_revision_date.to_date

    rules = rating_rules.where(charge_type: charge_type).valid_for_date(for_date.presence).all
    return unless rules.present?

    rules.map do |rule|
       if self.defined_by == Contract::DEFINED_BY_ATTACHED_VEHICLE
         attrs = {min_charges: rule.min_charges,
                  fixed_charges_per_unit: new_charge.to_f.round(2),
                  start_date: for_date}      
       else
         attrs = {min_charges: rule.min_charges,
                  fixed_charges: rule.fixed_charges,
                  forward_transportation_charges_per_unit: new_charge.to_f.round(2),
                  start_date: for_date}
       end
       rule.revised? ?
         rule.rerevise_and_create_rating_rule(attrs) :
         rule.revise_and_create_rating_rule(attrs)
    end
  end

  def revise_freight_charge(new_charge, for_date=nil)
    for_date = for_date.respond_to?(:to_date) ? for_date.to_date : next_revision_date.to_date
    freight_charge_revisions.create!(name: "DPH auto revision",
                                     effective_date: for_date,
                                     uom: rate_change_type.presence || PERCENTAGE,
                                     charge_sign: new_charge.to_f >= 0 ? '+' : '-',
                                     charge: new_charge.to_f.abs.round(2))
  end

  def get_curr_applicable_price(avg_curr_price)
    base_price = base_fuel_price.to_f
    absolute_dpi = avg_curr_price.to_f - base_price
    percentage_dpi = (base_price != 0) ? (absolute_dpi.to_f / base_price ) * 100 : 0.0

    dpi = increment_slab_type == "Percentage" ? percentage_dpi.to_f : absolute_dpi.to_f

    (dpi >= 0) ? [dpi - base_dpi_increment.to_f, 0].max : [dpi + base_dpi_decrement.to_f, 0].min
  end

  def get_no_of_slab_changes(avg_curr_price)
    dpi = get_curr_applicable_price(avg_curr_price)
    return nil unless increment_slab_value.to_f > 0

    slabs = dpi.to_f / increment_slab_value.to_f
    rounding_type = increment_slab_roundoff_type

    case rounding_type
      when Contract::ROUND_DOWN then slabs.floor
      when Contract::ROUND_UP   then slabs.ceil
      when Contract::ROUND_OFF  then slabs.round(0)
      else slabs
    end
  end


  def reset_next_revision_date(base_date=nil)
    return if average_revision_cycle_period.nil?

    self.next_revision_date = next_revision_date_for(base_date)
    save!
  end

  def next_revision_date_for(base_date=nil)
    base_date = base_date.respond_to?(:to_date) ? base_date.to_date : Date.today
    new_next_revision_date =  case average_revision_cycle_period
                              when "DAILY"
                                base_date + 1.day
                              when "WEEKLY"
                                (base_date + 1.week).beginning_of_week(:monday)
                              when "MONTHLY"
                                (base_date + 1.month).beginning_of_month
                              when "QUARTERLY"
                                (base_date + 3.months).beginning_of_quarter
                              when "FORTNIGHTLY"
                                mid_date = base_date.beginning_of_month + 14.days
                                  if base_date > mid_date
                                    base_date.next_month.beginning_of_month                           
                                  else
                                    mid_date + 1.day                            
                                  end
                              end
    new_next_revision_date
  end

  def get_facility_for_task(facility_type = nil, company = nil)
    return unless facility_type.present?
    case facility_type
    when 'Bill Processing'          then bill_processing_facility
    when 'Bill From/ Bill To'       then invoice_from.presence || invoice_to.presence
    else
      company&.primary_facility
    end
  end

  def create_additional_ref_modified_event!(current_user=nil, notes=nil)
    return nil if notes.blank? || current_user.blank?
    Lr.transaction do
      self.events.create!(:creator_id => current_user.try(:id),
                          :event_type => Event::GENERAL,
                          :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::GENERAL).try(:id),
                          :occurred_at => Time.now,
                          :reported_by => current_user.try(:name),
                          :event_location => current_user.try(:facility).try(:full_name),
                          :event_location_facility_id => current_user.try(:facility).try(:id),
                          :description => notes
                          )
    end
  end

  def inherit_contract_info
    "#{name} (#{customer_name}) -- #{provided_service_option&.name}"
  end

  private

  def validate_auto_revise_attrs?
    self.auto_revise_validation
  end


  def start_date_end_date_is_within_inherited_contract_validity
    if inherited_from_contract.present? &&
        inherited_from_contract.start_date.present? &&
        inherited_from_contract.end_date.present? &&
        (!start_date.between?(inherited_from_contract.start_date, inherited_from_contract.end_date) || 
         !end_date.between?(inherited_from_contract.start_date, inherited_from_contract.end_date))
      errors.add(:base, "Date not within range of freight inherited contract")
    end
    
    if additional_charge_inherited_from_contract.present? &&
        additional_charge_inherited_from_contract.start_date.present? &&
        additional_charge_inherited_from_contract.end_date.present? &&
        (!start_date.between?(additional_charge_inherited_from_contract.start_date, additional_charge_inherited_from_contract.end_date) || 
         !end_date.between?(additional_charge_inherited_from_contract.start_date, additional_charge_inherited_from_contract.end_date))
      errors.add(:base, "Date not within range of additional charges inherited contract")
    end
  end

  def start_date_end_date_is_within_internal_order
    if internal_order.present? && internal_order.start_date.present? && internal_order.end_date.present? &&
     (!start_date.between?(internal_order.start_date, internal_order.end_date) || !end_date.between?(internal_order.start_date, internal_order.end_date))
      errors.add(:base, "Date not within range of Internal Order")
    end
  end

  def contract_defined_by_must_be_same
     if inherited_from_contract.present? &&
         inherited_from_contract.defined_by.present? &&
         inherited_from_contract.defined_by != defined_by
       errors.add(:base, "Contract defined for should match with freight inherited contract")
     end

     if additional_charge_inherited_from_contract.present? &&
         additional_charge_inherited_from_contract.defined_by.present? &&
         additional_charge_inherited_from_contract.defined_by != defined_by
       errors.add(:base, "Contract defined for should match with additonal charges inherited contract")
     end
  end

  def set_attributes
    if self.service_option.present?
      service_option_id, service_category_type, ftl_or_ltl = service_option.split('|')
      self.provided_service_option_id = service_option_id
    end
    if service_category_type == ServiceCategory::TYPE_TRANSPORTATION && !is_for_full_load?
      self.defined_by = DEFINED_BY_CONSIGNMENT
    end
    if service_category_type == ServiceCategory::TYPE_SUPPLEMENTARY
      self.defined_by = DEFINED_BY_SUPPLEMENTARY_SERVICE
    end
  end


  def attached_vehicle_additional_charge_types
    @av_additional_charge_types ||= RatingRule.charge_types_for_tag(RatingRule::RATING_TAG_AVO)
  end

  def validate_invoice_from_to
    if (new_record? && (is_customer_contract.present? || is_vendor_contract.present?)) || 
      invoice_from_id_changed? || invoice_to_id_changed?
      #if invoice_to_id.blank? && !customer.try(:shipx_customer?)
      #   errors.add(:base, "Invoice To can't be blank")
      #elsif invoice_from_id.blank? && !vendor.try(:shipx_customer?)
      #  errors.add(:base, "Invoice From can't be blank")
      #end
      # errors.add(:base, "Invoice To can't be blank") if invoice_to_id.blank?
      # errors.add(:base, "Invoice From can't be blank") if invoice_from_id.blank?
    end
  end

  def validate_internal_order
    # errors.add(:base, "Internal Order Number can't be blank") if !customer.try(:shipx_customer?) && internal_order_id.blank?
  end  

  def fuel_effective_date_validation
    if fuel_effective_date.present? && fuel_effective_date > Date.tomorrow.to_time
      errors.add(:base, "Fuel Effective Date should not be future")
    end
  end

  def validate_payment_terms
    return nil unless payment_terms.present?
     _valid = case 
             when shipx_customer_id.present?
               CategoryCode.codes_for(CategoryCode::PAYMENT_TERMS, shipx_customer_id, true).include?(payment_terms)
             when creator_company_id.present?
               CategoryCode.codes_for(CategoryCode::PAYMENT_TERMS, creator_company_id, true).include?(payment_terms)
             end
    errors.add(:base, "Invalid Payment Term") unless _valid
  end

  def validate_for_freight_inheritance
    return nil if inherited_from_contract_id.blank? || new_record?
    errors.add(:base, "Contract has freight charge rules, cannot inherit freight charges from other contract") if rating_rules.where(charge_type: RatingRule::FREIGHT_CHARGE).exists?
    errors.add(:base, "Contract has freight revisions, cannot inherit freight charges from other contract") if freight_charge_revisions.exists?
  end

  def get_contract_type
    contract_type = nil
    logger.info "get_contract_type return before: #{$request}"
    contract_type = CUSTOMER if $request == "customer"
    contract_type = VENDOR   if $request == "vendor" or self.is_vendor_contract
    logger.info "get_contract_type return later: #{contract_type}"
    return contract_type
  end

  def validate_for_lane_id
    errors.add(:base, "Invalid Lane Name")
  end

  def validate_for_original_shipper_id
    errors.add(:base, "Invalid Original Customer")
  end

  def validate_for_billing_logic
    if company_group == "true"
      # # Add your custom validation logic here
      # # For example, validate if a certain field is present
      unless self.billing_logic_type.present?
        errors.add(:base, "Invalid Billing Logic.")
      end
    end
  end

  def validate_customer_id_presence
    # Only validate if it's a customer contract and company_group is not true
    if is_customer_contract.present? && (company_group == "true")
      if customer_id.blank?
        errors.add(:customer_id, 'Customer must be selected from auto-suggest')
      end
    end
  end


  def validate_for_inherited_contract_id
    return nil if inherited_from_contract_id.blank?
    valid = creator_company.inheritable_contracts(self,{contract_type: get_contract_type, rate_type: :freight}).map(&:id).include?(inherited_from_contract_id)
    errors.add(:base, "Invalid Inherited Contract Id") unless valid
  end

  def validate_for_additional_charges_inherited_contract_id
    return nil if additional_charge_inherited_from_contract_id.blank?
    valid = creator_company.inheritable_contracts(self,{contract_type: get_contract_type, rate_type: :additional}).map(&:id).include?(additional_charge_inherited_from_contract_id)
    errors.add(:base, "Invalid Additional charges Inherited Contract Id") unless valid
  end

  def validate_revision_charge
    errors.add(:base, "Fuel revision cannot be based on freight since Freight Charges are inherited") if inherited_from_contract_id.present? && revision_charge_type == RatingRule::FREIGHT_CHARGE
  end

  def set_payment_terms
    return nil unless payment_terms.present?
    _company_id = shipx_customer_id.presence || creator_company_id
    self.payment_terms = CategoryCode.code_objects_for_name(payment_terms, CategoryCode::PAYMENT_TERMS, _company_id).first&.name || self.payment_terms
  end

end

# == Schema Information
#
# Table name: contracts
#
#  id                                             :integer          not null, primary key
#  name                                           :string(255)
#  start_date                                     :date
#  end_date                                       :date
#  provided_service_option_id                     :integer
#  created_at                                     :datetime
#  updated_at                                     :datetime
#  vendor_id                                      :integer
#  customer_id                                    :integer
#  creator_company_id                             :integer
#  gc_or_lr_charge                                :decimal(12, 3)
#  notes                                          :text
#  credit_days                                    :integer
#  is_shipper_risk                                :boolean          default(FALSE)
#  is_cost_plus_model                             :boolean          default(FALSE)
#  is_payment_passing_through                     :boolean
#  request_id                                     :integer
#  weight_per_cft                                 :decimal(12, 3)
#  cost_plus_percentage                           :decimal(12, 3)   default(0.0)
#  when_to_invoice                                :string(255)      default("delivered_with_pod")
#  invoice_group                                  :string(255)      default("")
#  billing_cycle_period                           :string(255)      default("monthly")
#  billing_cycle_number_of_invoices_in_the_period :integer          default(1)
#  billing_cycle_starting_day                     :integer          default(1)
#  billing_cycle_starting_date                    :integer          default(1)
#  defined_by                                     :string(255)      default("truck")
#  is_defined_by_consignment                      :boolean
#  set_by_fuel                                    :boolean          default(FALSE)
#  base_fuel_price                                :decimal(12, 3)
#  upper_rate_revision_point                      :decimal(12, 3)
#  lower_rate_revision_point                      :decimal(12, 3)
#  upper_rate_revision_val                        :decimal(12, 3)
#  lower_rate_revision_val                        :decimal(12, 3)
#  revision_unit                                  :string(255)
#  fuel_location_id                               :integer
#  invoice_from_id                                :integer
#  invoice_to_id                                  :integer
#  creator_id                                     :integer
#  updater_id                                     :integer
#  trip_level_charge_required                     :boolean          default(FALSE)
#  invoice_print_group                            :string(255)      default("")
#  cost_center                                    :string(255)
#  profit_center                                  :string(255)
#  business_area                                  :string(255)
#  is_taxable                                     :boolean
#  payment_mode                                   :string(255)
#  original_shipper_id                            :integer
#  lane_id                                        :integer
#  can_accumulate_revision                        :boolean
#  fuel_effective_date                            :datetime
#  status                                         :string(255)      default("created")
#  suspended_at                                   :date
#  rounding_logic                                 :string(1)
#  attached_vehicle_period                        :string(50)
#  free_km_period                                 :string(50)
#  calendar_id                                    :integer
#  free_hours_per_day                             :decimal(12, 3)
#  is_adhoc                                       :boolean          default(FALSE)
#  fuel_type                                      :string(50)
#  inherited_from_contract_id                     :integer
#  rate_by_heaviest_load                          :boolean
#  internal_order_id                              :integer
#  when_to_provision                              :string(255)      default("delivered")
#  payment_terms                                  :string(255)
#  category                                       :string(255)
#  priority                                       :integer
#  fuel_location_type                             :string(255)
#  average_revision_cycle_period                  :string(255)
#  next_revision_date                             :date
#  automatic_charge_revision_required             :boolean          default(FALSE)
#  revision_charge_type                           :string(255)
#  increment_slab_type                            :string(255)
#  base_dpi_increment                             :float
#  base_dpi_decrement                             :float
#  increment_slab_value                           :float
#  increment_slab_roundoff_type                   :string(255)
#  rate_per_slab                                  :float
#  rate_change_type                               :string(255)
#  additional_charge_inherited_from_contract_id   :integer
#  pod_destination_facility_id                    :integer
#  bill_processing_facility_id                    :integer
#  accounting_facility_id                         :integer
#
# Indexes
#
#  idx_contracts_on_customer_vendor_provided_service_op  (customer_id,vendor_id,provided_service_option_id)
#  index_contracts_on_request_id                         (request_id)
#
