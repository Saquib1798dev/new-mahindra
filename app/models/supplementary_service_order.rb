class SupplementaryServiceOrder < ActiveRecord::Base
  include Notifiable
  include ExtendedProperties
  class ProvidedFor
    # :) Do this if you get error like 
    # uninitialized constant SupplementaryServiceOrder::ProvidedFor
    # ....
    # ... .rvm/gems/ruby-2.3.7/gems/acts_as_xapian-0.1.3/lib/acts_as_xapian/base.rb:56:in `block in acts_as_xapian'
  end
  belongs_to  :company
  belongs_to  :provided_service_option
  has_one     :service, through: :provided_service_option
  belongs_to  :service_provider, class_name: 'Company'
  belongs_to  :customer, class_name:'Company' 
  belongs_to  :facility
  belongs_to  :executed_facility, class_name: 'Facility'
  belongs_to  :customer_facility, class_name: 'Facility'
  belongs_to  :provided_for, polymorphic: true
  has_many    :supplementary_service_order_lines, dependent: :destroy 
  has_many    :attachments,     :as => :attachable, :dependent => :destroy, :class_name => '::Attachment'
  has_many    :supplementary_service_orders,  :as => :provided_for, :dependent => :destroy #Service order can have child service orders. 
  has_many    :events,          :as => :eventable, :dependent => :destroy
  belongs_to  :vendor_supplementary_service_order_bill, class_name: 'SuppServiceOrderBill', foreign_key: :vendor_supplementary_service_order_bill_id
  belongs_to  :customer_supplementary_service_order_bill, class_name: 'SuppServiceOrderBill', foreign_key: :customer_supplementary_service_order_bill_id
  has_many    :ct_tasks, class_name: "Ct::Task", as: :trackable, dependent: :destroy
  has_many    :holds, as: :entityable, dependent: :destroy
  has_many    :analytics_jobs, as: :entity, :dependent => :destroy
  
  before_validation :set_facility
  before_create :set_attributes_for_create
  after_create :update_service_order_number
  after_create :set_service_order_status
  after_commit :process_complete_on_create_so
  after_save :create_or_update_bills #Vendor can be added later. So, we need to do after save and not just after create.
  before_save :remove_zero_units_orderlines
  before_save :set_complete_on_create
  before_create :create_event_for_created
  before_update :create_event_for_updated, if: Proc.new { |so| !so.status_changed? }
  after_save :mark_bills_for_invoicing, if: Proc.new{ |so| so.status_previously_changed? && so.status == "Completed" }
  after_update :recompute_bills
  after_save  :trigger_analytics_job
  after_destroy :create_delete_analytics_job
  validates_presence_of       :company, :customer, :provided_service_option, :facility
  validates_presence_of       :customer_facility_id, if: Proc.new{ |so| so.is_inter_branch_service? }
  attr_accessor :created_through, :is_completed
  accepts_nested_attributes_for :customer_supplementary_service_order_bill, allow_destroy: true
  accepts_nested_attributes_for :vendor_supplementary_service_order_bill, allow_destroy: true
  accepts_nested_attributes_for :supplementary_service_order_lines, allow_destroy: true

  validate    :validate_service_order_number, if: Proc.new{|so| so.number_changed?}
  validate    :validate_customer_reference, if: Proc.new{|so| so.customer_reference_changed?}
  validate    :validate_vendor_reference, if: Proc.new{|so| so.vendor_reference_changed?}
  validate    :validate_service_provider
  validate    :validate_customer
  validate    :validate_facility
  validate    :validate_executed_facility
  validate    :validate_customer_facility
  validate    :orderlines_units
  validate    :validate_applicable_dates
  validate    :validate_provided_for_supplementary_services, :on => :create
  validate    :validate_cancellation, :if => Proc.new { |so| so.status_changed? && so.status == STATUS_CANCELED }
  validate    :extended_validation_on_create, on: :create
  validate    :extended_validation_on_update_or_complete, on: :update
  extend_properties_with    :sso_extended_properties, default: { can_complete_task_without_execution: true }, participants: :participants
  extend_properties_with    :sso_analytics_refs, default: Hash[ (0..20).map{ |i|  ["analytics_ref#{i}".to_sym, nil] } ], participants: :participants

  acts_as_xapian :texts => [:customer_name, :service_provider_name, :number, :vendor_reference,
                        :customer_reference, :provided_service_option_name, :service_category_name,
                        :status, :executed_facility_code, :executed_facility_name, :provided_for_name,
                        :customer_facility_code, :customer_facility_name],
                :terms => [[:customer_id_to_s, "C", "customer" ],
                        [:service_provider_id_to_s, "T", "service_provider"],
                        [:facility_id_to_s, "F", "facility"],
                        [:executed_facility_id_to_s, "L", "location"],
                        [:customer_facility_id_to_s, "CF", "customer_facility"],
                        [:company_id_to_s, "A", "company"] ],
                :eager_load => [:customer, :service_provider, :holds, :provided_for, :facility, :customer_facility, provided_service_option: [:service_option, provided_service: { service: :service_category } ] ]

  
  STATUS_CREATED = "Created"
  STATUS_IN_PROGRESS = "In Progress"
  STATUS_COMPLETED = "Completed"
  STATUS_CANCELED = "Canceled"
  VALID_STATUSES = [STATUS_CREATED, STATUS_IN_PROGRESS, STATUS_COMPLETED, STATUS_CANCELED]

  SUPPORTED_EVENTS = [Event::CREATED, Event::CANCELED, Event::UPDATED, Event::STARTED, Event::COMPLETED, Event::EXECUTED, Event::GENERAL]

  CREATED_THROUGH_IMPORT = "Through Import"
  CREATED_THROUGH_API    =  "Through API"
  
  [:customer_id, :service_provider_id, :facility_id, :executed_facility_id, :company_id, :customer_facility_id].each do |s|
    define_method("#{s}_to_s") { send(s)&.to_s }
  end

  def self.cancelation_reason_codes(company=nil)
    CategoryCode.code_objects_for("CancelationReasonCodeForServiceOrder",company).map(&:name).compact
  end

  def self.customer_bills_by_number(number, customer_id)
     _bills = self.where(number: number, customer_id: customer_id).reject(&:canceled?).map(&:customer_supplementary_service_order_bill).compact.uniq

     if _bills.blank? && number.match(/^SSO/i)
       _id = number.to_s.gsub(/^SSO/i, "").to_i
       _bills = self.where(id: _id, customer_id: customer_id).reject(&:canceled?).map(&:customer_supplementary_service_order_bill).compact.uniq
     end
     
     _bills
  end

  def self.vendor_bills_by_number(number, vendor_id)
     _bills = self.where(number: number, service_provider_id: vendor_id).reject(&:canceled?).map(&:vendor_supplementary_service_order_bill).compact.uniq

     if _bills.blank? && number.match(/^SSO/i)
       _id = number.to_s.gsub(/^SSO/i, "").to_i
       _bills = self.where(id: _id, service_provider_id: vendor_id).reject(&:canceled?).map(&:vendor_supplementary_service_order_bill).compact.uniq
     end
     
     _bills
  end

  def trigger_analytics_job
    return unless Rails.application.config.analytics_enabled && needs_analytics_trigger?
    analytics_jobs.create!(shipx_cust_id: shipx_customer.try(:id), status: AnalyticsJob::OPEN, true_entity_type: :SupplementaryServiceOrder)
    @analytics_job_triggered = true
  end

  def needs_analytics_trigger?
    Rails.application.config.analytics_enabled && !@analytics_job_triggered && shipx_customer.try(:analytics_enabled?)
  end

  def create_delete_analytics_job
    return unless Rails.application.config.analytics_enabled && shipx_customer.try(:analytics_enabled?)
    AnalyticsJob.create(entity_id: self.id, entity_type: self.class.name, shipx_cust_id: shipx_customer.try(:id), status: AnalyticsJob::DELETE_OPEN, true_entity_type: :SupplementaryServiceOrder)
  end


  def canceled?
    status == STATUS_CANCELED
  end

  def provided_for_name
    if self.provided_for_type == "Vehicle"
      provided_for.registration_number
    elsif self.provided_for_type == "TransportOrder"
      provided_for.number
    elsif self.provided_for_type == "Request"
      provided_for.reference_number
    end
  end

  def number
    self.read_attribute(:number).present? ? self.read_attribute(:number).to_s : "SSO#{id.to_s}"
  end

  def is_credit_debit_service?
    provided_service_option&.provided_service&.is_credit_debit_note_service
  end

  def date
    return requested_completion_date if status == STATUS_CREATED
    return expected_completion_date || requested_completion_date if status == STATUS_IN_PROGRESS
    return actual_completion_date if status == STATUS_COMPLETED
    return nil 
  end

  def transaction_date
    date
  end

  def transport_order_reference
    return number if number&.starts_with?("SSO")
    "SO #{number.presence || id}"
  end

  def customer_name
    customer&.name
  end

  def customer_code
    customer&.code
  end

  def provided_for_summary
    provided_for&.service_order_display_string || "#{provided_for&.class_name}: #{provided_for&.number || provided_for&.id}" if provided_for.present?
  end

  def event_template_priority_order(company_role_type)
    if company_role_type == EventNotificationSubscription::SERVICE_USER
      [customer_id, company_id].compact.uniq
    else
      [service_provider_id, company_id].compact.uniq
    end
  end

  def customer_facilities(event=nil)
    _cust = customer.presence || company
    [[self.executed_facility].compact, [], [_cust&.primary_facility], [event.try(:event_location_facility_for, [_cust&.id])]]
  end

  def service_provider_facilities(event=nil)
    _sp = service_provider.presence || company
    [[self.facility], [], [_sp&.primary_facility], [event.try(:event_location_facility_for, [_sp&.id])]]
  end

  def print_xml(event=nil)
    return @print_xml if @print_xml.present?
    service_order_lines_methods = [:units, :unit_type, :units_completed]
    charge_line_items_methods = [:display_description, :is_penalty]

    _proc = Proc.new do |op, rec|
      op[:builder].tag!('logo', service_provider.try(:logo))
      op[:builder].tag!('logo-small', service_provider.try(:logo, :small))
      op[:builder].tag!('service-provider-address-text',service_provider.try(:address_text))
      op[:builder].tag!('vendor-bill-number', vendor_supplementary_service_order_bill&.number)
      op[:builder].tag!('customer-bill-number', customer_supplementary_service_order_bill&.number)
      op[:builder].tag!('cst-number', Company.find_by_id(company_id).try(:cst_number))
      op[:builder].tag!('st-number', Company.find_by_id(company_id).try(:st_number))
      op[:builder].tag!('pan-number',Company.find_by_id(company_id).try(:pan_number))
      
      op[:builder].tag!('customer-address', customer.try(:primary_facility).try(:address))
      op[:builder].tag!('facility-address', facility.try(:address))
      op[:builder].tag!('executed-facility-address', executed_facility.try(:address))
      op[:builder].tag!('items-size', supplementary_service_order_lines.length)
      op[:builder].tag!('requested-date', requested_completion_date&.strftime("%d-%b-%Y"))
      op[:builder].tag!('start-date', start_date&.strftime("%d-%b-%Y"))
      op[:builder].tag!('actual-completion-date', actual_completion_date&.strftime("%d-%b-%Y"))
      op[:builder].tag!('applicable-start-date', applicable_start_date&.strftime("%d-%b-%Y"))
      op[:builder].tag!('applicable-end-date', applicable_end_date&.strftime("%d-%b-%Y"))
      op[:builder].tag!('executed-facility-company-name', Facility.find_by_id(executed_facility_id)&.company&.name)
      op[:builder].tag!('facility-company-name', Facility.find_by_id(facility_id)&.company&.name)

      op[:builder].tag!('shipx-customer-name',Company.find_by_id(company_id).try(:name))
      op[:builder].tag!('shipx-customer-address-text',Company.find_by_id(company_id).try(:address_text))
      op[:builder].tag!('customer-bill-payment-status', customer_supplementary_service_order_bill&.payment_mode&.titleize)
      op[:builder].tag!('vendor-bill-payment-status', vendor_supplementary_service_order_bill&.payment_mode&.titleize)
      op[:builder].tag!('customer-bill-invoice-status', customer_supplementary_service_order_bill&.invoice_status&.titleize)
      op[:builder].tag!('vendor-bill-invoice-status', vendor_supplementary_service_order_bill&.invoice_status&.titleize)
      
      supplementary_service_order_lines.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: service_order_lines_methods, include: {service_item: {only: [:display_name] } }, procs:[])
      customer_supplementary_service_order_bill&.get_charge_line_items&.to_xml(builder: op[:builder], root: 'customer-bill-charge-line-items',children: 'charge-line-item',skip_instruct: true, except: [], methods: charge_line_items_methods,  procs:[])
      vendor_supplementary_service_order_bill&.get_charge_line_items&.to_xml(builder: op[:builder], root: 'vendor-bill-charge-line-items',children: 'charge-line-item',skip_instruct: true, except: [], methods: charge_line_items_methods,  procs:[])
    end
    methods = [:number, :facility_id, :executed_facility_id, :status, :facility_name, :facility_code, :executed_facility_code, :executed_facility_name,
              :customer_name, :service_provider_name, :provided_for_summary, :provided_for_type, :provided_service_option_name, 
              :customer_reference, :vendor_reference, :barcode_url, :service_category_name]
    (1..5).each do |a|
      methods += ["service_label_for_ref_#{a}".to_sym, "ref_#{a}".to_sym]
    end

    
    @print_xml =  to_xml(skip_instruct: true, only: {}, methods: methods, procs: [_proc], include:{ vendor_supplementary_service_order_bill: {  methods: [:invoice_id]  },
    customer_supplementary_service_order_bill: {  methods: [:invoice_id, ] }
    }, root: 'supplementary_service_order')
  end

  def sms_xml(event=nil)
    print_xml
  end

  def email_xml(event=nil)
    print_xml
  end

  def shipx_message_xml(event=nil)
    print_xml
  end

  def create_event(description, event_type, occurred_at, event_location_facility_id=nil, reported_by=nil)
    self.events.build(creator_id: self.updater.try(:id), 
                      updater_id: self.updater.try(:id), 
                      description: description, 
                      event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.class&.name, event_type).try(:id), 
                      occurred_at: occurred_at.presence || DateTime.now,
                      event_location_facility_id: event_location_facility_id,
                      reported_by: reported_by.presence || nil )
  end

  (SUPPORTED_EVENTS - [Event::UPDATED]).each do |event_type|
    define_method("create_event_for_#{event_type.downcase}") do |description= nil, occurred_at= DateTime.now, event_location_facility_id=nil, reported_by=nil | 
      event_description = event_type == Event::CREATED && description.blank? ? "Service Order #{event_type.humanize} #{self.created_through}" : description
      create_event(event_description || "Service Order #{event_type.humanize}", event_type, occurred_at, event_location_facility_id, reported_by) 
    end
  end

  def create_event_for_updated(description=nil , occurred_at = DateTime.now, event_location_facility_id=nil, reported_by=nil)
    return unless changes.present?
    return if changes.size == 1 && changes.has_key?(:updater_id)
    company_ids = ["service_provider_id", "company_id", "customer_id"]
    facility_ids = ["facility_id", "executed_facility_id", "customer_facility_id"]
    description = "Service Order Updated:"+ self.changes.map{|k, change|
      next if k == "updater_id"
      unless change[0] == change[1]
        if company_ids.include?(k)
          "#{k.humanize} changed from '#{Company.find_by_id(change[0])&.name}' to '#{Company.find_by_id(change[1])&.name}'"
        elsif facility_ids.include?(k)
          "#{k.humanize} changed from '#{Facility.find_by_id(change[0])&.name}' to '#{Facility.find_by_id(change[1])&.name}'"
        else
          "#{k.humanize} changed from '#{change[0]}' to '#{change[1]}'"
        end
      end
     }.compact.join("; ") if description.nil? && self.changes.present?
     description = description + " "
     description += supplementary_service_order_lines.map { |ol| ol.changes.map{|key,ol_change| unless ol_change[0] == ol_change[1] 
          " #{ServiceItem.find_by_id(ol.try(:service_item_id)).try(:display_name).humanize} => #{key.humanize} changed from '#{ol_change[0]}' to '#{ol_change[1]}'"
         end
       }.compact.join(", ") if ol.units_changed?  }.join(" ") if supplementary_service_order_lines.present?

    create_event(description, Event::UPDATED, occurred_at, event_location_facility_id, reported_by)
  end

  def service_provider_name
    service_provider&.name
  end

  def service_provider_code
    service_provider&.code
  end

  def provided_service_option_name
    provided_service_option&.name
  end

  def provided_service_option_applicable_dates_mandatory
    provided_service_option&.applicable_date_mandatory
  end
  
  def provided_service_option_is_inter_branch
    provided_service_option&.is_inter_branch
  end

  def service_category_name
    provided_service_option&.service_category_name
  end

  def service_provided_to_customer
    customer.present? ? provided_service_option&.can_customer_be_provided_supplementary_service(customer) : provided_service_option&.provided_to_customer
  end

  def service_billed_to_customer
    customer.present? ? provided_service_option&.can_customer_be_billed_for_supplementary_service(customer) : provided_service_option&.billed_to_customer
  end

  def service_provided_by_vendor
    service_provider.present? ? provided_service_option&.can_vendor_provide_provided_supplementary_service(service_provider) : provided_service_option&.provided_by_vendor
  end

  def service_billed_by_vendor
    service_provider.present? ? provided_service_option&.can_vendor_bill_for_provided_supplementary_service(service_provider) : provided_service_option&.billed_by_vendor
  end

  def service_complete_on_create?
    provided_service_option&.complete_on_create || false
  end

  def service_is_credit_or_debit_note
    provided_service_option&.is_credit_debit_note_service || false
  end

  (1..5).each do |a|
    define_method("service_label_for_ref_#{a.to_s}") { provided_service_option&.send("label_for_ref_#{a.to_s}") }
  end

  def executed_facility_name
    executed_facility&.name
  end

  def facility_name
    facility&.name
  end

  def customer_facility_name
    customer_facility&.name
  end

  def customer_facility_code
    customer_facility&.code
  end

  def executed_facility_code
    executed_facility&.code
  end

  def facility_code
    facility&.code
  end

  def area_office_id
    facility&.area_office_facility_id
  end

  def area_facility_code
    facility&.area_office&.code
  end

  def regional_office_id
    facility&.regional_office_facility_id
  end

  def regional_facility_code
    facility&.regional_office&.code
  end

  def barcode_base_name
    "SO_Barcode_#{id}_#{number}"
  end

  def generate_bar_code
    TranstechHelper.generate_barcode(barcode_base_name, number)
  end
  
  def barcode_url
    TranstechHelper.barcode_url(barcode_base_name)
  end

  def service_order_print_template(current_company=nil)
   'service_order_print'
  end

  def generate_supplementary_service_order_event!(attrs={})
    event_description = attrs[:description] .presence || nil
    event_location_facility_id = attrs[:event_location_facility_id].presence || nil
    SupplementaryServiceOrder.transaction do
        create_event_for_general("Service Order General Event- #{event_description}", attrs[:occurred_at], event_location_facility_id, attrs[:reported_by] )
        self.save!
     end
  end

  def set_service_order_status
    return unless self.status == STATUS_CREATED && self.created_through.present?
    return if @complete_on_create # doing this because we dont want to trigger end_service when this flag is set since its already taken care of in another call back
    raise ShipxException.new("Cannot start the service order, vendor required", self) if service_provided_by_vendor && service_provider.blank? && self.start_date.present?
    if self.is_completed
      completion_date = self.requested_completion_date 
      completion_date = DateTime.now if completion_date.blank?
      _start_date = self.start_date.blank? || @complete_on_create ? completion_date : self.start_date
      validate_before_completion_of_service_order(completion_date, _start_date)
      raise ShipxException.new(errors.full_messages.join(", "), self) if errors.count > 0
      if SidekiqWorker.is_worker_active?(EndServiceOrderWorker)
        Rails.logger.info("Sidekiq active - queuing EndServiceOrderWorker")
        EndServiceOrderWorker.perform_async(self.id, self.created_through, completion_date)
      else
        Rails.logger.info("Sidekiq inactive - using Delayed Job for end_service_order!")
        self.send_later(:end_service_order!, self.created_through, completion_date)
      end      
    elsif supplementary_service_order_lines.present? && supplementary_service_order_lines.sum(&:units) == supplementary_service_order_lines.sum(&:units_completed)
      occurred_at =  self.actual_completion_date
      occurred_at = DateTime.now if occurred_at.blank?
      _start_date = self.created_through.include?(SupplementaryServiceOrder::CREATED_THROUGH_IMPORT) || self.created_through.include?(SupplementaryServiceOrder::CREATED_THROUGH_API) || self.start_date.present? ? self.start_date : occurred_at
      _start_date = occurred_at if _start_date.blank?
      validate_before_completion_of_service_order(occurred_at, _start_date)
      raise ShipxException.new(errors.full_messages.join(", "), self) if errors.count > 0
      if SidekiqWorker.is_worker_active?(EndServiceOrderWorker)
        Rails.logger.info("Sidekiq active - queuing EndServiceOrderWorker")
        EndServiceOrderWorker.perform_async(self.id, self.created_through, occurred_at)
      else
        Rails.logger.info("Sidekiq inactive - using Delayed Job for end_service_order!")
        send_later(:end_service_order!, self.created_through, occurred_at)
      end  
    elsif supplementary_service_order_lines.present? && supplementary_service_order_lines.sum(&:units_completed) > 0
      _start_date = self.start_date.present? ? self.start_date : DateTime.now
      validate_before_starting_service_order(_start_date)
      raise ShipxException.new(errors.full_messages.join(", "), self) if errors.count > 0
      if SidekiqWorker.is_worker_active?(StartServiceOrderWorker)
        Rails.logger.info("Sidekiq active - queuing StartServiceOrderWorker")
        StartServiceOrderWorker.perform_async(self.id, self.created_through, _start_date)
      else
        Rails.logger.info("Sidekiq inactive - using Delayed Job for end_service_order!")
        send_later(:start_service_order!, self.created_through, _start_date)
      end 
    elsif self.start_date.present?
      validate_before_starting_service_order(self.start_date)
      raise ShipxException.new(errors.full_messages.join(", "), self) if errors.count > 0
      if SidekiqWorker.is_worker_active?(StartServiceOrderWorker)
        Rails.logger.info("Sidekiq active - queuing StartServiceOrderWorker")
        StartServiceOrderWorker.perform_async(self.id, self.created_through, self.start_date)
      else
        Rails.logger.info("Sidekiq inactive - using Delayed Job for end_service_order!")
        send_later(:start_service_order!, self.created_through, self.start_date)
      end #handling the condition to start the service order
    end
  end

  def start_service_order!(event_description, occurred_at)
    validate_before_starting_service_order(occurred_at)
    unless errors.present?
      self.status = STATUS_IN_PROGRESS
      SupplementaryServiceOrder.transaction do
        create_event_for_started("Service Order Started- #{event_description}", occurred_at )
        self.start_date = occurred_at || DateTime.now 
        flag = self.save!
        self.reload #I have to do this in order to fech the latest from db and not in memory data due to dirty model concept
      end
    end
  end

  def end_service_order!(event_description, occurred_at)
    _start_date = !@complete_on_create && (event_description.include?(SupplementaryServiceOrder::CREATED_THROUGH_IMPORT) || event_description.include?(SupplementaryServiceOrder::CREATED_THROUGH_API) ||self.start_date.present?) ? self.start_date : occurred_at
    _start_date = occurred_at.presence || DateTime.now if _start_date.blank?
    validate_before_completion_of_service_order(occurred_at, _start_date)
    unless errors.present?
      start_service_order!(event_description.presence || "", _start_date.presence || DateTime.now) if status == STATUS_CREATED
      self.status = STATUS_COMPLETED
      SupplementaryServiceOrder.transaction do
        create_event_for_completed("Service Order Completed- #{event_description}", occurred_at)
        self.actual_completion_date = occurred_at || DateTime.now
        self.save!
      end
    end
  end

  def cancel_service_order!(event_description, occurred_at, cancelation_reason)
    errors.add(:base, "Service Order cannot be canceled once started. Please choose to end Service Order") if status == STATUS_IN_PROGRESS
    errors.add(:base, "Service Order cannot be canceled in current state") if [STATUS_CANCELED, STATUS_COMPLETED].include?(status)
    errors.add(:base, "Service Order cannot be canceled for future date") if date_in_future?(occurred_at)
    unless errors.present?
      self.status = STATUS_CANCELED
      self.cancelation_reason = cancelation_reason
      SupplementaryServiceOrder.transaction do
        create_event_for_canceled("Service Order Canceled- #{event_description}", occurred_at )
        vendor_supplementary_service_order_bill.cancel! if vendor_supplementary_service_order_bill.present?
        customer_supplementary_service_order_bill.cancel! if customer_supplementary_service_order_bill.present?
        ct_tasks.where(status: Ct::Task::OPEN).all.map(&:close!)
        self.save!
      end
    end
  end

  def execute_service_order!(supplementary_service_order_lines_params, event_description, occurred_at)
    errors.add(:base, "Service Order cannot be executed in the current state. ") if [STATUS_COMPLETED, STATUS_CANCELED].include?(status)
    errors.add(:base, "Service Order cannot be executed for future date") if date_in_future?(occurred_at)
    _start_date = status == STATUS_CREATED ? occurred_at : self.start_date
    errors.add(:base, "Service order cannot be executed before start date") if !before_start_date?(occurred_at, _start_date)
    unless errors.present?
      start_service_order!("", _start_date) if status == STATUS_CREATED
      self.status = STATUS_IN_PROGRESS
      SupplementaryServiceOrder.transaction do
      execution_event_description = ""
        supplementary_service_order_lines_params.each do |l|
          order_line = self.supplementary_service_order_lines.find_by_id(l[:id])
          # We don't want user to change anything else while executing task.
          units_completed_initial = order_line.units_completed.to_f
          units_completed_final = l[:units_completed]
          errors.add(:base, "Units Completed cannot be more than units") if units_completed_final > order_line.units.to_f
          order_line.update_attributes!({units_completed: l[:units_completed]}) if order_line.present? && !errors.present?
          execution_event_description += "#{order_line.service_item&.display_name}: Units Completed- #{units_completed_initial} => #{units_completed_final}; "
        end
        create_event_for_executed("Service Order Executed- #{event_description} #{execution_event_description}", occurred_at )
        self.save!
      end
    end
  end
  def create_general_event(attrs, event_type=Event::GENERAL) #this is reqd to generate event when associated attachment is deleted, invoked from attachment
    event_description = attrs[:description]
    event_location_facility_id = nil
    create_event_for_general("Service Order General Event- #{event_description}", attrs[:occurred_at], event_location_facility_id, attrs[:reported_by] )
    self.save!
  end

  def set_complete_on_create
    @complete_on_create ||= service_complete_on_create? && self.new_record?
    true
  end

  def process_complete_on_create_so
    return unless @complete_on_create && !@complete_on_create_so_processed
    return if service_provided_by_vendor && service_provider.blank? 
    @complete_on_create_so_processed = true
    supplementary_service_order_lines.each do |order_line|
      order_line.update_attributes!({units_completed: order_line.units})
    end
    end_service_order!("Complete Service on Create", [self.requested_completion_date, Time.current].min)
    create_or_update_bills
    [:delete_and_recompute_charges, :mark_for_invoicing!, :generate_invoice].each do |_method|
      customer_supplementary_service_order_bill&.send(_method)
      vendor_supplementary_service_order_bill&.send(_method)
    end
  end

  def recompute_bills
    return if @complete_on_create
    return unless facility_id_previously_changed?
    if SidekiqWorker.is_worker_active?(DeleteRecomputeChargesWorker)
      Rails.logger.info("supplementary---DeleteRecomputeChargesWorker---")
      DeleteRecomputeChargesWorker.perform_in(10.seconds, customer_supplementary_service_order_bill.class.name, customer_supplementary_service_order_bill.id) if customer_supplementary_service_order_bill.present?
      DeleteRecomputeChargesWorker.perform_in(10.seconds, vendor_supplementary_service_order_bill.class.name, vendor_supplementary_service_order_bill.id) if vendor_supplementary_service_order_bill.present?
      Rails.logger.info("supplementary---delete_and_recompute_charges---")
    else
      if SidekiqWorker.is_worker_active?(DeleteRecomputeChargesWorker)
        Rails.logger.info("challan---DeleteRecomputeChargesWorker---")
        DeleteRecomputeChargesWorker.perform_in(10.seconds, customer_supplementary_service_order_bill.class.name, customer_supplementary_service_order_bill.id)  if customer_supplementary_service_order_bill.present?
        Rails.logger.info("challan---delete_and_recompute_charges---")
      else
        customer_supplementary_service_order_bill.send_later(:delete_and_recompute_charges)  if customer_supplementary_service_order_bill.present?
      end

      if SidekiqWorker.is_worker_active?(DeleteRecomputeChargesWorker)
        Rails.logger.info("challan---DeleteRecomputeChargesWorker---")
        DeleteRecomputeChargesWorker.perform_in(10.seconds, vendor_supplementary_service_order_bill.class.name, vendor_supplementary_service_order_bill.id) if vendor_supplementary_service_order_bill.present?
        Rails.logger.info("challan---delete_and_recompute_charges---")
      else
        vendor_supplementary_service_order_bill.send_later(:delete_and_recompute_charges)  if vendor_supplementary_service_order_bill.present?
      end
    end
  end

#  def build_customer_supplementary_service_order_bill(params)
#    return nil if !params.present? || customer == company
#    params['shipper_id'] = self.customer_id
#    params['service_provider_id'] = self.company.id
#    params['provided_service_option_id'] = self.provided_service_option_id
#    return SuppServiceOrderBill.new(params)
#  end

#  def build_vendor_supplementary_service_order_bill(params)
#    return nil if !params.present? || service_provider == company
#    unless self.provided_service_option&.can_vendor_bill_for_provided_supplementary_service(service_provider) 
#      errors.add(:message, "Service cannot be billed by vendor")
#      return nil
#    end
#    params['shipper_id'] = self.company.id
#    params['service_provider_id'] = self.service_provider.id
#    _provided_service_option_id = self.provided_service_option&.provided_supplementary_service_for_vendor(service_provider)&.id
#    if _provided_service_option_id.present?
#      params['provided_service_option_id'] = _provided_service_option_id
#    else
#      errors.add(:message, "Service is not provided by Vendor")
#      return nil
#    end
#    return SuppServiceOrderBill.new(params)
#  end

  def get_provided_service_option_for_vendor
    return @provided_service_option_for_vendor if  @provided_service_option_for_vendor.present?
    provided_service_option = service_provider&.provided_supplementary_service_options&.find_by_service_option_id(self.provided_service_option&.service_option&.id) 
    @provided_service_option = provided_service_option if provided_service_option&.provided_service&.provided_to_customer
  end

## Call this from controller in create with current_user
  def set_facility
    self.facility = get_facility unless facility.present?
  end

  def get_facility(current_user=nil)
    if executed_facility_id.present? && company.facilities.find_by_id(executed_facility_id).present?
      _facility = executed_facility
    else
      _facility = Facility.find_by_id(company.pickup_branch(executed_facility, nil, nil, false, current_user))
    end
    _facility = company.primary_facility unless _facility.present?
    return _facility
  end
    
  def self.get_provided_for(provided_for_type, provided_for_id, provided_for_number, current_company)
    case provided_for_type.downcase
    when 'lr', 'challan', 'transportorder'
      if provided_for_id.present?
        provided_for = current_company.lrs.find_by_id(provided_for_id) || current_company.challans_or_outgoing_lrs.find_by_id(provided_for_id)
      elsif provided_for_number.present?
        provided_for = current_company.lrs.find_by_number(provided_for_number) || current_company.challans_or_outgoing_lrs.find_by_number(provided_for_number)
      end
      raise "Unable to find Requested For #{provided_for_type}:#{provided_for_id}" unless provided_for.present?
    when 'quote', 'request'
      if provided_for_id.present?
        provided_for = Quote.find_by_id(provided_for_id)
        if provided_for.present?
          provided_for = nil if provided_for.booked_response&.service_provider !=  current_company
        end
        raise "Unable to find Requested For #{provided_for_type}:#{provided_for_id}" unless provided_for.present?
      end
    when 'vehicle'
      if provided_for_id.present?
        provided_for = current_company.managed_vehicles.find_by_id(provided_for_id) || current_company.owned_vehicles.find_by_id(provided_for_id)
      elsif provided_for_number.present?
        provided_for = current_company.managed_vehicles.find_by_registration_number(provided_for_number) || current_company.owned_vehicles.find_by_number(provided_for_number)
      end
      raise "Unable to find Requested For #{provided_for_type}:#{provided_for_id}" unless provided_for.present?
    when 'manifest'
      if provided_for_id.present?
        provided_for = current_company.manifests.find_by_id(provided_for_id)
      elsif provided_for_number.present?
        provided_for = current_company.manifests.find_by_number(provided_for_number)
      end
      raise "Unable to find Requested For #{provided_for_type}:#{provided_for_id}" unless provided_for.present?
    else
      raise "Unable to find Requested For #{provided_for_type}:#{provided_for_id}" unless provided_for.present?
    end
    return provided_for
  end

  def vehicle_number
    return nil unless provided_for.is_a?(Vehicle)
    provided_for.registration_number
  end

  def is_inter_branch_service?
    provided_service_option&.provided_service.is_inter_branch
  end

  def summary
    "Supplementary Service / #{executed_facility&.name} / #{provided_service_option_name} / #{provided_for_summary}"
  end

  def reconcilable_summary
     summary
  end

  def reconcilable_summary_for_lines
    supplementary_service_order_lines.group("unit_type").sum(:units_completed).map{|k,v| "#{v.to_f} #{k}"}.join(", ")
  end

  def show_hold_link
    hold = self.holds
    hold_type = HoldType.fetch_entity(self.class.name)
    return false if [STATUS_COMPLETED, STATUS_CANCELED].include?(status)
    return (hold_type.length !=0 && (hold.length == 0 || hold.length != hold_type.length))
  end

  def show_unlock_hold_link
    return holds.present?
  end

  def holds_title
    return '' unless holds.present?
    holds.map { |h| [h.hold_type&.hold_type, h.remarks].reject(&:blank?).join(" => ")}.join("\n")
  end

  def participants
    Array.new.tap do |array|
      array << {:role => :company, :company_id => company_id}
      array << {:role => :service_provider, :company_id => service_provider_id}
    end
  end

  def get_facility_for_task(facility_type = nil, company = nil)
    return unless facility_type.present?
    contract = customer_supplementary_service_order_bill&.contract.presence || vendor_supplementary_service_order_bill&.contract
    _facility = nil

    if facility_type == 'Bill From/ Bill To' && contract.blank?
      _supplementary_service_order_bill = customer_supplementary_service_order_bill.presence || vendor_supplementary_service_order_bill
      _facility = if _supplementary_service_order_bill.try(:internal_supplementary_service_order_bill?)
                     _supplementary_service_order_bill&.invoice_from_facility.presence || _supplementary_service_order_bill&.invoice_to_facility
                 elsif _supplementary_service_order_bill&.supplementary_service_order_bill?
                     _supplementary_service_order_bill&.service_provider_facility&.effective_invoice_facility.presence || _supplementary_service_order_bill&.invoice_to_facility
                 end
    end
    case facility_type
    when 'Bill Processing'          then contract&.bill_processing_facility
    when 'Bill From/ Bill To'       then contract&.invoice_from.presence || contract&.invoice_to.presence || _facility
    when 'Service Facility'         then facility
    when 'Customer Facility'        then customer_facility
    else
      company&.primary_facility
    end
  end

  def shipx_customer
    company
  end

  def customer_group_id
    self.customer&.company_group_id
  end

  private 

  def set_attributes_for_create

    self.status ||= STATUS_CREATED
    self.service_provider_id = self.attributes["company_id"] if !self.provided_service_option&.provided_by_vendor && self.service_provider_id.blank?
  end

  def update_service_order_number 
    self.update_column(number, "SSO#{id}")  unless self.number.present?
  end

  def create_or_update_bills
    # Vendor Bill
    if !self.vendor_supplementary_service_order_bill.present? && self.service_provider_id.present? && self.company_id != self.service_provider_id && self.provided_service_option&.can_vendor_bill_for_provided_supplementary_service(self.service_provider)
      _provided_service_option = self.provided_service_option&.provided_supplementary_service_for_vendor(service_provider)
      _provided_service_option_id = _provided_service_option.id
      _service_id = _provided_service_option&.provided_service&.service&.id
      unless _provided_service_option_id.present?
        errors.add(:base, "Service is not provided by Vendor")
      end
      vendor_bill = self.create_vendor_supplementary_service_order_bill!({shipper: self.company, service_provider: self.service_provider, provided_service_option_id:  _provided_service_option_id, number: "#{self.number}-v", payment_mode: SuppServiceOrderBill::TO_BILL, service_id: _service_id })
      self.update_column(:vendor_supplementary_service_order_bill_id, vendor_bill.id)
    end
    # vendor bill update if vendor changes
    if self.vendor_supplementary_service_order_bill.present? && self.service_provider_id.present? && self.company_id != self.service_provider_id && self.vendor_supplementary_service_order_bill&.service_provider_id != self.service_provider_id && self.provided_service_option.can_vendor_bill_for_provided_supplementary_service(self.service_provider)
    ## TODO: In certain cases we may even need to delete bill and nilify bill id on service order
      _provided_service_option_id = self.provided_service_option&.provided_supplementary_service_for_vendor(service_provider)&.id
      unless _provided_service_option_id.present?
        errors.add(:base, "Service is not provided by Vendor")
      end
      vendor_bill = self.vendor_supplementary_service_order_bill
      vendor_bill.service_provider = self.service_provider
      vendor_bill.provided_service_option_id = _provided_service_option_id
      vendor_bill.invoice_id = nil if vendor_bill&.invoice.present? && ![Invoice::SUBMITTED, Invoice::CLOSED].include?(vendor_bill&.invoice&.status)
      vendor_bill.save!
      if SidekiqWorker.is_worker_active?(DeleteRecomputeChargesWorker)
        Rails.logger.info("supplementary---DeleteRecomputeChargesWorker---")
        DeleteRecomputeChargesWorker.perform_in(10.seconds, self.vendor_supplementary_service_order_bill.class.name, self.vendor_supplementary_service_order_bill.id)
        Rails.logger.info("supplementary---delete_and_recompute_charges---")
      else
        self.vendor_supplementary_service_order_bill.send_later(:delete_and_recompute_charges)
      end
    elsif self.vendor_supplementary_service_order_bill.present? && (!self.service_provider_id.present? || self.company_id == self.service_provider_id || !self.provided_service_option&.can_vendor_bill_for_provided_supplementary_service(service_provider))
       #delete the previous vendor bill if service provider is not present or doesnt provide this service on vendor update
       self.vendor_supplementary_service_order_bill.delete
       self.vendor_supplementary_service_order_bill_id = nil #nillify when we delete vendor bill
    end
    # Customer Bill
    if self.customer.present? && (self.company_id != self.customer_id || self.is_inter_branch_service?) && self.provided_service_option&.can_customer_be_billed_for_supplementary_service(customer) && !customer_supplementary_service_order_bill.present?
      customer_bill = self.create_customer_supplementary_service_order_bill!({shipper: self.customer, service_provider: self.company, provided_service_option: self.provided_service_option, number: "#{self.number}-c" , payment_mode: SuppServiceOrderBill::TO_BILL, service_id: self.provided_service_option&.provided_service&.service.id })
      self.update_column(:customer_supplementary_service_order_bill_id, customer_bill.id)
    end
    if self.vendor_supplementary_service_order_bill.present? && self.status == STATUS_COMPLETED
      #create a cost-revenue relationship with customer bill or lr here on create or update of bills when so is completed only, not before that
      #the method create cost revenue for so bill will take care of deleting existing revenue contributers and then proceed
      bill = self.vendor_supplementary_service_order_bill

      if SidekiqWorker.is_worker_active?(CreateCostRevenueForServiceOrderBillWorker)
        Rails.logger.info("Sidekiq active - queuing CreateCostRevenueForServiceOrderBillWorker")
        CreateCostRevenueForServiceOrderBillWorker.perform_async(bill.id)
      else
        Rails.logger.info("Sidekiq inactive - falling back to Delayed Job for create_cost_revenue_for_service_order_bill")
        bill.send_later(:create_cost_revenue_for_service_order_bill)
      end
      #self.vendor_supplementary_service_order_bill.send_later(:create_cost_revenue_for_service_order_bill)
    end
  end


#  def set_attributes_for_bills
#    if (!self.service_provider_id.present? || self.company_id == self.service_provider_id || !self.provided_service_option&.can_vendor_bill_for_provided_supplementary_service(service_provider)) && !vendor_supplementary_service_order_bill.present?
#      vendor_supplementary_service_order_bill = nil
#    elsif !vendor_supplementary_service_order_bill.present?
#      _provided_service_option_id = self.provided_service_option&.provided_supplementary_service_for_vendor(service_provider)&.id
#      unless _provided_service_option_id.present?
#        errors.add(:base, "Service is not provided by Vendor")
#      end
#      self.vendor_supplementary_service_order_bill = self.create_vendor_supplementary_service_order_bill!({shipper: self.company, service_provider: self.service_provider, provided_service_option_id:  _provided_service_option_id}) 
#      logger.info("Vendor Bill is " + self.vendor_supplementary_service_order_bill.to_json)
#    elsif vendor_supplementary_service_order_bill.present?
#      vendor_supplementary_service_order_bill.shipper_id = self.company_id
#      vendor_supplementary_service_order_bill.service_provider_id = self.service_provider_id
#      _provided_service_option_id = self.provided_service_option&.provided_supplementary_service_for_vendor(service_provider)&.id 
#      if _provided_service_option_id.present?
#        vendor_supplementary_service_order_bill.provided_service_option_id = _provided_service_option_id
#      else
#        errors.add(:message, "Service is not provided by Vendor")
#      end
#    end
#    if (!self.customer.present? || self.company_id == self.customer_id || !self.provided_service_option&.can_customer_be_billed_for_supplementary_service(customer)) && !customer_supplementary_service_order_bill.present?
#      self.customer_supplementary_service_order_bill = nil
#    elsif !customer_supplementary_service_order_bill.present?
#      self.customer_supplementary_service_order_bill = self.create_customer_supplementary_service_order_bill!({shipper: self.customer, service_provider: self.company, provided_service_option: self.provided_service_option})
#    elsif customer_supplementary_service_order_bill.present?
#      customer_supplementary_service_order_bill.shipper_id = self.customer_id
#      customer_supplementary_service_order_bill.service_provider_id = self.company_id
#      customer_supplementary_service_order_bill.provided_service_option_id = self.provided_service_option_id
#    end
#  end

  def validate_service_order_number
    return if number.nil?
    errors.add(:number, "already taken") if SupplementaryServiceOrder.exists? ["number = ? AND status != ? AND company_id = ?", number, STATUS_CANCELED, company_id ]
  end

  def validate_customer_reference
    return if customer_reference.blank?
    errors.add(:customer_reference, "already taken") if SupplementaryServiceOrder.exists? ["customer_reference = ? AND status != ? AND customer_id = ?", customer_reference, STATUS_CANCELED, customer_id ]
  end

  def validate_vendor_reference
    return if vendor_reference.blank?
    errors.add(:vendor_reference, "already taken") if SupplementaryServiceOrder.exists? ["vendor_reference = ? AND status != ? AND service_provider_id = ?", vendor_reference, STATUS_CANCELED, service_provider_id ]
  end

  def validate_service_provider
    return if service_provider.nil?
    if service_provider == company && company.is_a?(ServiceProvider)
      return if is_inter_branch_service? || service_is_credit_or_debit_note || !provided_service_option&.provided_by_vendor
    end
    errors.add(:vendor, "is invalid") if is_inter_branch_service? && service_provider != company
    errors.add(:service_provider_id, "is invalid") if  !company.vendors.find_by_id(service_provider_id).present? && !is_inter_branch_service?
    errors.add(:base, "Vendor cannot provide this service" ) unless service_provided_by_vendor && !is_inter_branch_service?
  end

  def validate_customer
    return if customer == company
    errors.add(:customer, "is invalid") if is_inter_branch_service? && customer != company
    errors.add(:customer, "is invalid") if !company.primary_customers.find_by_id(customer_id).present? && !is_inter_branch_service?
    errors.add(:base, "Customer cannot be provided this service" ) unless provided_service_option&.can_customer_be_provided_supplementary_service(customer) && !is_inter_branch_service?
  end

  def validate_facility
    #facility must be owned by company (shipx customer)
    errors.add(:facility, "is invalid") unless [company, customer, service_provider].compact.uniq.detect { |c| c.facilities.where(id: facility_id).exists? }
  end

  def validate_executed_facility
    return unless executed_facility.present?
    errors.add(:executed_facility, "is invalid") unless [company, customer, service_provider].compact.uniq.detect { |c| c.facilities.where(id: executed_facility_id).exists? }
  end

  def validate_customer_facility
    return unless is_inter_branch_service?
    errors.add(:customer_facility_id, "is invalid") unless company.facilities.find_by_id(facility_id).present?
  end 

  def orderlines_units
    return unless changes.present?
    return unless provided_service_option&.provided_service&.service_items.present?
    return if status_changed? && (status == STATUS_CANCELED || status == STATUS_COMPLETED)
    errors.add(:base, "Units must be entered for atleast one service item" ) unless supplementary_service_order_lines.select{|so| so.units > 0}.present?
    supplementary_service_order_lines.each do |ol|
      errors.add(:base, "Units Completed should not be greater than units" ) if ol.units.present? && ol.units_completed.present? && ol.units_completed > ol.units
    end
  end

  def remove_zero_units_orderlines
    self.supplementary_service_order_lines = self.supplementary_service_order_lines.select{|so| so.units.to_f >0}
  end

  def validate_applicable_dates
    if provided_service_option&.applicable_date_mandatory && (applicable_start_date.blank? || applicable_end_date.blank?)
      errors.add(:base, "Effective start and end dates are mandatory")
      return
    end
    errors.add(:base, "Effective End Date must be after Effective Start Date") if applicable_start_date.present? && applicable_end_date.present? && applicable_end_date < applicable_start_date
  end

  def validate_cancellation
    errors.add(:base, "Invoice is submitted, cannot cancel Service Order") if customer_supplementary_service_order_bill.try(:invoice).try(:uneditable?) || vendor_supplementary_service_order_bill.try(:invoice).try(:uneditable?)
  end

  def validate_provided_for_supplementary_services
    return unless provided_service_option.present?
    if provided_service_option&.service_category_name == "Generic Supplementary"
      errors.add(:base, "Provided for is not allowed for Generic Supplementary") if provided_for.present? 
      return
    end
    case provided_service_option&.service_category_name
    when 'Transportation Supplementary'
      errors.add(:base, "Service: #{provided_service_option_name} requires a challan/lr/request to be specified as Provided for") if provided_for.blank? || !(provided_for.is_a?(TransportOrder) || provided_for.is_a?(Request) || provided_for.is_a?(Manifest) || provided_for.is_a?(Invoice))
    when 'Vehicle Supplementary'
      errors.add(:base, "Service: #{provided_service_option_name} requires a vehicle to be specified as Provided for ") if provided_for.blank? || !provided_for.is_a?(Vehicle)
    else
      return
    end
  end

  def extended_validation_on_create
    ExtensionManager.call_extension(:validate_service_order_on_create, participants, supplementary_service_order: self)
  end

  def extended_validation_on_update_or_complete
    return if @extended_validation_on_update_or_complete
    @extended_validation_on_update_or_complete = true
    extn_name = self.changed? && self.status_changed? && self.status == STATUS_COMPLETED ? :validate_service_order_on_complete  : :validate_service_order_on_update
    ExtensionManager.call_extension(extn_name, participants, supplementary_service_order: self)
  end

  def mark_bills_for_invoicing
    return if @complete_on_create
    return unless self.status == STATUS_COMPLETED
    if vendor_supplementary_service_order_bill.present?
      vendor_supplementary_service_order_bill.mark_for_invoicing! 
      vendor_supplementary_service_order_bill.compute_rate_offline
    end
    if customer_supplementary_service_order_bill.present?
      customer_supplementary_service_order_bill.mark_for_invoicing! 
      customer_supplementary_service_order_bill.compute_rate_offline
    end
  end

  def date_in_future?(dat)
    return false unless dat.present?
    dat.is_a?(String) ?  Time.zone.parse(dat) > (Time.now + 2.minutes) : dat > (Time.now + 2.minutes)
  end

  def before_start_date?(occurred_at, _start_date)
    return false unless occurred_at.present?
    return false if _start_date.blank?
    _sanitized_start_date = _start_date.is_a?(String) ? Time.zone.parse(_start_date) : _start_date
    occurred_at.is_a?(String) ?  Time.zone.parse(occurred_at) >= _sanitized_start_date : occurred_at >= _sanitized_start_date
  end

  def validate_before_starting_service_order(occurred_at)
    errors.add(:base, "Service Order cannot be started without selecting Vendor") if service_provided_by_vendor && !service_provider.present?
    errors.add(:base, "Service Order cannot be started in current state") unless status == STATUS_CREATED
    errors.add(:base, "Service Order cannot be started for future date") if date_in_future?(occurred_at)
  end

  def validate_before_completion_of_service_order(occurred_at, _start_date)
    unless can_complete_task_without_execution
      errors.add(:base, "Service Order cannot be completed with partial execution or without executing service") if self.supplementary_service_order_lines.detect{ |ol| ol.units_completed < ol.units }.present?
    end
    errors.add(:base, "Service Order cannot be ended in current state") unless [STATUS_CREATED, STATUS_IN_PROGRESS].include?(status)
    errors.add(:base, "Service Order cannot be completed for future date") if date_in_future?(occurred_at)
    _sanitized_start_date = _start_date.is_a?(String) ?  Time.zone.parse(_start_date) : _start_date
    errors.add(:base, "Service Order cannot be started for future date") if date_in_future?(_sanitized_start_date)
    errors.add(:base, "Service Order cannot be completed before Start Date of #{TranstechHelper.notify_date(_sanitized_start_date)}") if !before_start_date?(occurred_at, _sanitized_start_date)
    ExtensionManager.call_extension(:validate_service_order_on_complete, participants, supplementary_service_order: self)
  end


end

# == Schema Information
#
# Table name: supplementary_service_orders
#
#  id                                           :integer          not null, primary key
#  company_id                                   :integer
#  provided_service_option_id                   :integer
#  service_provider_id                          :integer
#  customer_id                                  :integer
#  facility_id                                  :integer
#  provided_for_id                              :integer
#  provided_for_type                            :string(255)
#  executed_facility_id                         :integer
#  status                                       :string(20)
#  applicable_start_date                        :datetime
#  applicable_end_date                          :datetime
#  billing_date                                 :datetime
#  start_date                                   :datetime
#  requested_completion_date                    :datetime
#  expected_completion_date                     :datetime
#  actual_completion_date                       :datetime
#  customer_reference                           :string(50)
#  vendor_reference                             :string(50)
#  ref_1                                        :string(255)
#  ref_2                                        :string(255)
#  ref_3                                        :string(255)
#  ref_4                                        :string(255)
#  ref_5                                        :string(255)
#  vendor_supplementary_service_order_bill_id   :integer
#  customer_supplementary_service_order_bill_id :integer
#  number                                       :string(50)
#  cancelation_reason                           :string(50)
#  notes                                        :string(200)
#  creator_id                                   :integer
#  updater_id                                   :integer
#  created_at                                   :datetime
#  updated_at                                   :datetime
#  customer_facility_id                         :integer
#
# Indexes
#
#  index_on_customer_id_and_customer_reference                       (customer_id,customer_reference)
#  index_on_service_provider_id_and_vendor_reference                 (service_provider_id,vendor_reference)
#  index_supplementary_service_orders_on_company_id                  (company_id)
#  index_supplementary_service_orders_on_company_id_and_facility_id  (company_id,facility_id)
#  index_supplementary_service_orders_on_company_id_and_number       (company_id,number)
#  index_supplementary_service_orders_on_number                      (number)
#
