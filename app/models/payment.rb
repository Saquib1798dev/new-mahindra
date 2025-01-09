class Payment < ActiveRecord::Base
  # stampable
  audited
  include Notifiable
  include Xmlable

  class PaymentEntity
    # :) 
  end

  ADVANCE_HIRE  = 'advance_hire'
  MISCELLANEOUS = 'miscellaneous'
  BALANCE_HIRE  = 'balance_hire'
  WALLET_RECHARGE = 'wallet_recharge'
  TDS = 'tds'
  PAYMENT_TYPES = [ADVANCE_HIRE, BALANCE_HIRE, MISCELLANEOUS, TDS, WALLET_RECHARGE]
  #PAYMENT_MODES = CategoryCode.codes_for('PaymentModeType')
  STATUS_TO_PAY = 'to_be_paid'
  STATUS_PAID   = 'paid'
  STATUS_CANCELED = 'canceled'
  STATUS_INITIATED = "initiated"
  PAYMENT_GATEWAY = "PaymentGateway"
  USER_PAYMENT_STATUSES = [ STATUS_TO_PAY, STATUS_PAID ]
  PAYMENT_STATUSES = USER_PAYMENT_STATUSES + [ STATUS_CANCELED, STATUS_INITIATED ]
  AVAILABLE_IMPLEMENTATIONS = ["DummyPaymentIntegration","CcavenuePaymentIntegration", "PayuPaymentIntegration"]

  has_many      :events,          :as => :eventable, :dependent => :destroy
  has_many      :message_details,           :as => :messageable
  has_many      :ledger_entries, as: :ledger_entry_entity, dependent: :destroy
  has_one       :pg_payment, inverse_of: :payment
  belongs_to    :ledger
  belongs_to    :payment_entity, :polymorphic => true
  belongs_to    :payor, :class_name => 'Company'
  belongs_to    :payee, :class_name => 'Company'
  belongs_to    :payee_payment_account, :class_name => 'PaymentAccount'
  belongs_to    :payor_payment_account, :class_name => 'PaymentAccount'
  validates_numericality_of   :amount, :greater_than => 0 , :if => Proc.new{|pay| pay.payment_type != "tds" }
  validates     :payment_type, :inclusion => { :in =>  PAYMENT_TYPES }
  # validates     :payment_mode, :inclusion => { :in => PAYMENT_MODES }
  #validates     :status, :inclusion => {:in => PAYMENT_STATUSES }
  validates     :payment_date, :presence => true
  validate      :payment_date_cannot_be_in_future
  validate      :validate_payee_payment_account
  validate      :validate_payor_payment_account
  validate      :validate_ledger
  validate      :tds_amount_range
  validate      :advance_hire_amount_range
  validate      :validate_payment_mode
  validate      :extended_validation_on_payment
  before_save   :set_fields
  before_save   :set_reference_name, :if => Proc.new { |pay| pay.ref1_name.blank? || pay.ref2_name.blank? || pay.ref3_name.blank? }
  before_create :set_before_create_fields
  before_create  :create_creation_event
#  after_save    :credit_ledger_entry
  before_update  :create_updation_event, :unless => Proc.new { |pay| pay.active_changed? && !pay.active? }
  before_update  :create_cancellation_event, :if => Proc.new { |pay| pay.active_changed? && !pay.active? }
  # attr_accessible :amount, :notes, :payment_date, :payment_mode, :ref1, :ref2, :ref3, :payee_payment_account_id, :tds_percentage, :status, :payment_type, :payor_id, :payee_id, :payor_published, :payee_published, :payor_payment_account_id, :ledger_id, :sequence_number, :tds_amount, :system_payment_mode,
  # :tds_percentage_cc_id, :tds_amount_calculated

  # acts_as_xapian :texts => [:payor_company_name, :payee_company_name, :notes, :payment_mode,
  #                           :shipx_payment_reference, :display_status, :ref1, :ref2, 
  #                           :payee_account_number, :payee_account_name, :payee_account_provider, 
  #                           :payee_account_provider_identifier, :payment_entity_class, :payment_type 
  #                           ],               
  #                :values => [ [:amount, 0, "amount", :number],
  #                            [:payment_date_int, 1, "payment_date", :number] 
  #                            ],
  #                :terms => [[:payee_id_to_s, 'R', 'recipient'], 
  #                           [:payor_id_to_s, 'S', 'sender'],
  #                           [:service_provider_id_to_s, 'T', 'service_provider']
  #                          ]
          
attr_accessor :payment_mode_type_category_code_id, :tds_amount_calculated

  [:payee_id, :payor_id, :service_provider_id].each do |s|
    define_method("#{s}_to_s") { send(s)&.to_s }
  end

  [:payee, :payor].each do |s|
    define_method("#{s}_company_name") { send(s)&.name }
    define_method("#{s}_company_code") { send(s)&.code }
  end

  [1, 2, 3].each do |i|
    define_method("reference_#{i.to_s}_name") do
      if system_payment_mode == "NEFT"
        case 
        when i == 1
          "Account Number"
        when i == 2
          "Account Provider / Bank Name"
        when i == 3
          "Account Provider Identifier / IFSC Code"
        else 
          nil
        end
      else 
        send("ref#{i.to_s}_name".to_sym)
      end
    end
    define_method("reference_#{i.to_s}") do
      if system_payment_mode == "NEFT"
        case
        when i == 1 
          payee_payment_account&.account_number
        when i == 2
          payee_payment_account&.account_provider_name
        when i == 3
          payee_payment_account&.account_provider_identifier
        else
          nil
        end
      else
        send("ref#{i}".to_sym)
      end
    end
  end

  def event_template_priority_order(company_role_type)
    if company_role_type == EventNotificationSubscription::SERVICE_USER
      [payor_id, payee_id].compact.uniq
    else
      [payee_id, payor_id].compact.uniq
    end
  end

  def initiate_pg_payment(payment_tid, attrs)
    _pg_payment = create_pg_payment({payment_tid: payment_tid, pg_status: "initiating", payee_name: attrs[:payee_name], payee_email_id: attrs[:payee_email_id], payee_phone_no: attrs[:payee_phone_no]})
    begin
      payment_gateway = payment_tid.payment_gateway
      attrs = payment_gateway.initiate_payment(self)
      _pg_payment.update_attributes!(pg_uniq_id: attrs[:pg_uniq_id], payment_url: attrs[:payment_url], qr_code: attrs[:qr_code], initiate_payment_response: attrs[:initiate_payment_response])
      self.payee_payment_account = payment_tid&.payment_account if payment_tid&.payment_account.present?
      self.status = STATUS_INITIATED
      save!
    rescue Exception => e
      _pg_payment.update_attributes!(initiate_payment_response:e.message, pg_status: "Errored")
      self.payee_payment_account = payment_tid&.payment_account if payment_tid&.payment_account.present?
      self.status = STATUS_CANCELED
      self.active = false
      logger.error ([e.message]+e.backtrace).join($/)
      self.errors.add(:base, e.message)
      false
    end
  end

  def check_pg_status(forced=false)
    return unless pg_payment&.payment_tid.present?
    return if !forced && [STATUS_CANCELED, STATUS_PAID].include?(status) #Don't want to check if status is already paid / canceled
    _pg_payment = pg_payment
    begin
      payment_gateway = pg_payment.payment_gateway
      attrs = payment_gateway.check_status(self)
      if can_create_payment_failed_event?(attrs[:pg_status])
        create_payment_failed_event(attrs)
        _pg_payment.update_attributes!(latest_status_response: attrs[:latest_status_response])
      else
      _pg_payment.update_attributes!(latest_status_response: attrs[:latest_status_response], pg_status: attrs[:pg_status])
      self.status = payment_gateway.payment_status(attrs[:pg_status])
      self.active = false if self.status == STATUS_CANCELED
      self.save! if self.changed?
      true
      end
    rescue Exception => e
      _pg_payment.update_attributes!(latest_status_response: e.message)
      logger.error ([e.message]+e.backtrace).join($/)
      errors.add(:base, e.message)
      false
    end
  end

  def can_create_payment_failed_event?(status)
    pg_payment&.payment_tid&.impl_class == "PayuPaymentIntegration" && ["failure", "failed"].include?(status.to_s.downcase)
  end

  def create_payment_failed_event(attrs)
    _occured_at = Time.zone.parse(attrs[:createdOn].to_s).presence || DateTime.now
    if events.where(event_type: "GENERAL", description: "Payment failed.").where("occurred_at >= ?", _occured_at).blank?
      self.events.create!(:creator_id => self.creator.try(:id),
                        :updater_id => self.creator.try(:id),
                        :description => "Payment failed.",
                        :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, "GENERAL").try(:id),
                        :occurred_at => _occured_at)
    end
    return true
  end

  def edit_payment_entry_allowed?
    active? && !paid? && payment_mode != PAYMENT_GATEWAY
  end

  def cancel_payment_entry_allowed?
    active? && !paid? &&
    (payment_mode != PAYMENT_GATEWAY || pg_payment&.cancel_initiated?)
  end

  def cancel
    begin
      self.cancel!
      true
    rescue Exception => e
      errors.clear
      errors.add(:base, e.message)
      false
    end
  end

  def cancel!
    raise ShipxException.new("Cannot cancel payment", self) unless cancel_payment_entry_allowed?
    Payment.transaction do
      pg_payment&.cancel_initiated! if payment_mode == PAYMENT_GATEWAY
      self.active = false
      self.status = STATUS_CANCELED
      self.save!
    end
  end

  def can_user_cancel_paid_payment(current_company, current_user)
    if self.payor == current_company
      cancel_paid_payment_entry_allowed? && current_user&.has_privilege?(:can_cancel_paid_vendor_payments)
    elsif self.payee == current_company
      cancel_paid_payment_entry_allowed? && current_user&.has_privilege?(:can_cancel_paid_customer_receipts)
    else
      false
    end
  end

  def cancel_paid_payment_entry_allowed?
    active? && paid? && payment_mode != PAYMENT_GATEWAY && !payor_published && !payee_published
  end

  def cancel_paid_payment
    begin
      raise ShipxException.new("Cannot cancel payment", self) unless cancel_paid_payment_entry_allowed?
      self.cancel_paid_payment!
      true
    rescue Exception => e
      errors.clear
      errors.add(:base, e.message)
      false
    end
  end

  def cancel_paid_payment!
    raise ShipxException.new("Cannot cancel payment", self) unless cancel_paid_payment_entry_allowed?
    Payment.transaction do
      self.active = false
      self.status = STATUS_CANCELED
      self.save!
    end
  end

  def customer_facilities(event = nil)
    [[], [], [payor&.primary_facility], [event.try(:event_location_facility_for, [payor&.id])]]
  end

  def service_provider_facilities(event = nil)
    [[], [], [payee&.primary_facility], [event.try(:event_location_facility_for, [payee&.id])]]
  end

  def display_status
    active ? status : 'canceled'
  end

  def paid?
    status == STATUS_PAID
  end

  def payment_date_int
    payment_date.strftime('%Y%m%d').to_i
  end

  def payment_date_cannot_be_in_future
    if payment_date.present? && payment_date > Time.current
      errors.add(:payment_date, "can't be in future") 
    end 
  end

  def extended_validation_on_payment
    ExtensionManager.call_extension(:validate_while_recording_payment, participants, payment: self, user: get_current_user)
  end

  def get_current_user
    return unless Payment.respond_to?(:stamper_class) && Payment.stamper_class.respond_to?(:stamper)
    User.find_by_id(Payment.stamper_class.stamper) if Payment.stamper_class.stamper.present?
  end

  def participants
    if payment_entity_type == "TransportOrder" || payment_entity_type == "Invoice"
      payment_entity.participants
    else
      []
    end
  end

  def self.payment_types(payment_entity_type=nil)
    return  [[WALLET_RECHARGE.humanize, WALLET_RECHARGE]] if payment_entity_type == 'Ledger'
    PAYMENT_TYPES.map { |type| [type.humanize, type] if type != WALLET_RECHARGE && type != TDS}.compact 
  end

  def print_template(company=nil)
    'payment_print'
  end

  def service_provider
    payment_entity.is_a?(Challan) ? payment_entity.shipper : payment_entity.respond_to?(:service_provider) ? 
                                    payment_entity.service_provider : nil
  end

  def service_provider_id
    service_provider&.id
  end

  def payment_entity_class
    payment_entity&.class&.name
  end

  def print_xml(event=nil)
    _proc = Proc.new do |op, rec|
      op[:builder].tag!('payment-entity-number', payment_entity.try(:number).presence || payment_entity&.id)
      op[:builder].tag!('payment-entity-class', payment_entity&.class&.name)
      op[:builder].tag!('payment-entity-total-charge', TranstechHelper.notify_price(payment_entity.try(:total_charge)))
      op[:builder].tag!('payment-entity-state', payment_entity.try(:status))
      op[:builder].tag!('logo', service_provider.try(:logo))
      op[:builder].tag!('logo-small', service_provider.try(:logo, :small))
      op[:builder].tag!('payor-name', payor.try(:name))
      op[:builder].tag!('payee-name', payee.try(:name))
      op[:builder].tag!('payment-type', payment_type.try(:titleize))
      op[:builder].tag!('payment-type-upcase', payment_type.try(:titleize).upcase)
      op[:builder].tag!('status', display_status&.titleize)
      op[:builder].tag!('payment-date', TranstechHelper.notify_date(payment_date))
      op[:builder].tag!('shipx-payment-reference', shipx_payment_reference.presence || id)
      op[:builder].tag!('reference_2', system_payment_mode == "NEFT" ?  payee_payment_account.masked_account_number : reference_2 )
      op[:builder].tag!('event-recorded-by', event.try(:creator).try(:name))
      op[:builder].tag!('vhc-number', payment_entity.try(:transport_order_reference)) if payment_entity_type == 'TransportOrder'
      op[:builder].tag!('vhc-number', payment_entity.try(:number)) if payment_entity_type == 'Invoice'
      op[:builder].tag!('original-shipper-name',payment_entity.respond_to?(:original_shipper_name, true)? payment_entity.try(:original_shipper_name) : '')
      op[:builder].tag!('currency-code', shipx_customer.try(:currency_code))
      op[:builder].tag!('tds-description', self.try(:tds_percentage))
    end

    methods = [:id, :payment_entity_id, :payment_entity_type, :amount, :tds_amount, :tds_percentage, :amount_paid, :notes, :payment_mode, :payment_details,
              :reference_1, :reference_3, :reference_1_name, :reference_2_name, :reference_3_name]
    pg_payment_methods = [:payment_tid_id, :payment_tid_name, :pg_status, :payment_tid_impl_class, :qr_code, :payment_url, :payee_name, :payee_email_id, :payee_phone_no]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: [_proc], root: 'payment', include: {pg_payment: {only: {}, methods: pg_payment_methods}} )
  end

  def sms_xml(event=nil)
    print_xml(event)
  end

  def amount_paid
    amount.to_f - tds_amount.to_f
  end

  def email_xml(event=nil)
    print_xml(event)
  end

  def shipx_message_xml(event=nil)
    print_xml(event)
  end

  def from_payment_details
    "Paid From- #{payor_payment_account&.masked_account_number}, Bank Name: #{payor_payment_account&.account_provider_name}, IFSC Code: #{payor_payment_account&.account_provider_identifier} \n" if system_payment_mode == "NEFT" && payor_payment_account.present?
  end

  def from_unmasked_payment_details
    "Paid From- #{payor_payment_account&.account_number}, Bank Name: #{payor_payment_account&.account_provider_name}, IFSC Code: #{payor_payment_account&.account_provider_identifier} \n" if system_payment_mode == "NEFT" && payor_payment_account.present?
  end

  def payment_details
    _detail = system_payment_mode == "Fuel Card" ? "#{ref1_name}/Coupon No.: #{ref1}, #{ref2_name}: #{ref2}, #{ref3_name}: #{ref3}" : "#{ref1_name}: #{ref1}, #{ref2_name}: #{ref2}, #{ref3_name}: #{ref3}" unless ["Cash", "PaymentGateway"].include?(system_payment_mode)
    _detail = "#{from_payment_details} Paid To- Bank Account: #{payee_payment_account&.masked_account_number}, Bank Name: #{payee_payment_account&.account_provider_name}, IFSC Code: #{payee_payment_account&.account_provider_identifier}, #{ref3_name}: #{ref3}" if payee_payment_account.present?
    _detail = "Wallet: #{ledger&.ledger_name}" if system_payment_mode == "Wallet"
    _detail
  end

  def unmasked_payment_details
    _detail = "#{ref1_name}: #{ref1}, #{ref2_name}: #{ref2}, #{ref3_name}: #{ref3}" unless ["Cash", "PaymentGateway"].include?(system_payment_mode)
    _detail = "#{from_unmasked_payment_details} Paid To- Bank Account: #{payee_payment_account&.account_number}, Bank Name: #{payee_payment_account&.account_provider_name}, IFSC Code: #{payee_payment_account&.account_provider_identifier}, #{ref3_name}: #{ref3}" if payee_payment_account.present?
    _detail = "Wallet: #{ledger&.ledger_name}" if system_payment_mode == "Wallet"
    _detail
  end

  def short_details
    _detail = "#{amount} #{payment_mode}"
    _detail += " (#{payment_details})" 
    _detail += " (#{notes})" if notes.present?
    _detail += " received by #{creator.try(:name)} on #{payment_date.strftime('%d-%b-%Y %I:%M %p')}"
  end

  def shipx_customer
    return @shipx_customer if @shipx_customer.present?
    @shipx_customer = payment_entity&.shipx_customer.presence || service_provider&.shipx_customer
  end

  def update_payment_attrs(_params)
    _attrs = [:amount, :notes, :payment_date, :payment_mode, :ref1, :ref2, :ref3, :ref1_name, :ref2_name, :ref3_name, :payee_payment_account_id, :payor_payment_accounts, :tds_percentage, :tds_amount, :status, :payor_payment_account_id, :ledger_id, :system_payment_mode, :tds_percentage_cc_id]
    params = (_params[:payment] || _params || {} ).slice(*_attrs)
    status_paid_and_changed = params[:status].present? && params[:status] == "paid" && status == "to_be_paid" #recently_changed didn't work
    logger.info("status paid and changed: " + status_paid_and_changed.to_s)
    Payment.transaction do
      unless params[:tds_percentage].present?
      self.tds_amount = params[:tds_amount]
      self.tds_percentage = nil
      end
      if self.system_payment_mode != params["system_payment_mode"]
        self.ref1_name = get_ref1_name(params["system_payment_mode"])
        self.ref2_name = get_ref2_name(params["system_payment_mode"])
        self.ref3_name = get_ref3_name(params["system_payment_mode"])
      end
      return false unless self.update_attributes!(params)
      return true if  !status_paid_and_changed 
      return true if !payment_entity.is_a?(Ledger) &&  !ledger.present?
      if  payment_entity.is_a?(Ledger) 
        _ledger = payment_entity
        if _ledger.credit!("Wallet Recharge: #{payment_mode} #{payment_details}", amount.to_f - tds_amount.to_f, self)
          return true # Today wallet to wallet transfer is not possible. If it is we should not return here. We have both credit and debit wallet in same transaction
        else
          errors.add(:base, _ledger.errors.full_messages.join(","))
          raise ActiveRecord::Rollback
        end
      end
      if ledger.present? 
        # If reached here, it means status was changed to paid from to_be_paid. If ledger is present, we must debit ledger here. Obviously it was not debited earlier than this. 
        if ledger.debit!("Paid for #{payment_entity&.class&.name}: #{payment_entity&.number.presence || payment_entity&.id}", amount.to_f- tds_amount.to_f, self)
          return true
        else
          errors.add(:base, ledger.errors.full_messages.join(","))
          raise ActiveRecord::Rollback
        end
      end
    end
  end

  def mark_paid
    return if status == Payment::STATUS_PAID
    Payment.transaction do
      self.update_attributes!(status: Payment::STATUS_PAID)

      if payment_entity.is_a?(Invoice) && payment_entity&.credit_ledger.present?
        unless payment_entity.credit_ledger.credit!("Credited back from #{payment_entity&.class&.name}: #{payment_entity&.number.presence}", amount.to_f, self)
          errors.add(:base, payment_entity.credit_ledger.errors.full_messages.join(","))
          raise ActiveRecord::Rollback
        end
      end

      return true if !payment_entity.is_a?(Ledger)
      _ledger = payment_entity
      if _ledger.credit!("Wallet Recharge: #{payment_mode} #{payment_details}", amount.to_f - tds_amount.to_f, self) 
        true
      else
        errors.add(:base, _ledger.errors.full_messages.join(","))
        raise ActiveRecord::Rollback
      end
    end
  end

  def payment_entity_detail
    payment_entity.respond_to?(:payment_entity_detail) ? payment_entity&.payment_entity_detail : "#{payment_entity&.class&.name}: #{payment_entity&.number.presence || payment_entity&.id}"
  end

  def self.get_ref1_name(payment_mode=nil)
    case payment_mode
    when "Cheque" then "Cheque No."
    when "Fuel Card" then "Card No."
    when "Card" then "Card No."
    when "NEFT" then "Account No."
    when "DD" then "DD No."
    when "Cash" then ""
    when "Wallet" then "Wallet"
    when "UPI" then "Transaction ID"
    when "PaymentGateway" then ""
    else "Receipt No."
    end
  end

  def get_ref1_name(pay_mode=nil)
    payment_mode = pay_mode.presence || self.system_payment_mode
    self.class.get_ref1_name(payment_mode)
  end

  def self.get_ref2_name(payment_mode=nil)
    case payment_mode
    when "UPI" then "UPI ID"
    when "Card", "Fuel Card" then "Issued By"
    when "Cash", "Wallet" then ""
    when "PaymentGateway" then ""
    else "Bank Name"
    end
  end

  def get_ref2_name(pay_mode=nil)
    payment_mode = pay_mode.presence || self.system_payment_mode
    self.class.get_ref2_name(payment_mode)
  end
  
  def get_ref3_name(pay_mode=nil)
    payment_mode = pay_mode.presence || self.system_payment_mode
    ["Card","NEFT"].include?(payment_mode) ? "UTR No" : ["Cheque","Fuel Card","DD"].include?(payment_mode) ? "Bank Reference" : ""
  end

  def payment_entity_number
    payment_entity.try(:number)
  end

  def payment_entity_customer_facility
    return @payment_entity_customer_facility if @payment_entity_customer_facility.present? 
    if payment_entity.is_a?(TransportOrder)
       @payment_entity_customer_facility = payment_entity.invoice.try(:customer_address).presence || Facility.where(id: payment_entity.try(:invoice_to_facility_id)).first
    elsif payment_entity.is_a?(Invoice)
       @payment_entity_customer_facility = payment_entity.customer_address
    end
  end

  def payment_entity_vendor_facility
    return @payment_entity_vendor_facility if @payment_entity_vendor_facility.present? 
     if payment_entity.is_a?(TransportOrder)
       @payment_entity_vendor_facility = payment_entity.invoice.try(:vendor_address).presence || Facility.where(id: payment_entity.try(:invoice_from_facility_id)).first
    elsif payment_entity.is_a?(Invoice)
       @payment_entity_vendor_facility = payment_entity.vendor_address
    end
  end

  def payment_entity_customer_facility_code
     payment_entity_customer_facility.try(:code)
  end

  def payment_entity_customer_facility_id
     payment_entity_customer_facility.try(:id)
  end

  def payment_entity_vendor_facility_code
    payment_entity_vendor_facility.try(:code)
  end

  def payment_entity_vendor_facility_id
    payment_entity_vendor_facility.try(:id)
  end

  def payment_entity_invoice_group
    payment_entity.invoice_group if payment_entity.respond_to?(:invoice_group)
  end

  def system_payment_mode
    read_attribute(:system_payment_mode).presence || payment_mode
  end

  def self.list_of_payment_mode_types_based_on_ref(c=nil, company_id=nil, applicable_to = nil, exclude_wallet = false, for_cod_payment = false, include_payment_gateway=false)
    system_payment_modes = (for_cod_payment ? CategoryCode::COD_SYSTEM_PAYMENT_MODE_TYPES : CategoryCode.where(category:["System Payment Mode", "SystemPaymentMode"]).pluck(:name)) || []
    system_payment_modes -= ["Wallet"] if exclude_wallet
    system_payment_modes += ["PaymentGateway"] if include_payment_gateway # Payment Gateway is intentionally not part of system payment mode right now
    return [] if c.blank?
    query = CategoryCode.where(:category => c, reference_2: [applicable_to, "Both"], reference_1: system_payment_modes)
    query = query.where(company_id: CategoryCode.category_code_companies(company_id))
    query = query.where(reference_4: "Yes") if for_cod_payment
    query = query.map { |c| [c.name, c.id] }
  end

  def self.payment_modes_for_chargeable(company_id=nil, applicable_to=nil, exclude_wallet=false, include_payment_gateway=false)
    system_payment_modes = CategoryCode.where(category:["System Payment Mode", "SystemPaymentMode"]).pluck(:name) || []
    system_payment_modes -= ["Wallet"] if exclude_wallet
    system_payment_modes += ["PaymentGateway"] if include_payment_gateway # Payment Gateway is intentionally not part of system payment mode right now
    list = CategoryCode.where(category: CategoryCode::PAYMENT_MODE_TYPE, reference_2: [applicable_to, "Both"], company_id: CategoryCode.category_code_companies(company_id))
    list = list.where(reference_1: system_payment_modes)
    list.map  do |pm|
      { payment_mode: pm.name,
        payment_mode_id: pm.id,
        system_payment_mode: pm.reference_1,
        ref1_name: get_ref1_name(pm.reference_1),
        ref2_name: get_ref2_name(pm.reference_1),
        applicable_for_cod: CategoryCode::COD_SYSTEM_PAYMENT_MODE_TYPES.include?(pm.reference_1) && pm.reference_4 == "Yes"}
    end
  end

  def self.payment_mode_by_name(c = nil, company_id = nil, _name = nil)
    c.present? ? CategoryCode.where(:category => c, :name => _name, :company_id=> CategoryCode.category_code_companies(company_id)).last : nil
  end

  def self.payment_modes(c=nil, company_id=nil, applicable_to = nil)
    c.present? ? CategoryCode.where(:category=> c, reference_2: [applicable_to, "Both"], :company_id=> CategoryCode.category_code_companies(company_id)).map{ |cat| cat.name } : []
  end

  def payment_entity_credit_ledger
    @payment_entity_credit_ledger ||= payment_entity.credit_ledger if payment_entity.is_a?(Invoice) && payment_entity.credit_ledger.present?
  end

  def tds_percentage_category
    @tds_percentage_category ||= CategoryCode.where(category: "TDSPercentage", id: tds_percentage_cc_id).first if tds_percentage_cc_id.present?
  end

  def mark_as_completed(user = nil)
    return if is_completed?
    Payment.transaction do
      self.is_completed = true
      create_completed_event(user)
      save!
    end
  end

  private

  def set_reference_name
    return unless ref1_name.blank? || ref2_name.blank? || ref3_name.blank?
    self.ref1_name = ref1_name.presence || get_ref1_name
    self.ref2_name = ref2_name.presence || get_ref2_name
    self.ref3_name = ref3_name.presence || get_ref3_name
  end


  def set_fields
    self.payee_payment_account = self.payee_payment_account unless [PAYMENT_GATEWAY, "NEFT"].include?(self.system_payment_mode)
    self.payor_payment_account = nil unless self.system_payment_mode == 'NEFT' 
    self.ledger = nil unless self.system_payment_mode == 'Wallet'
    if tds_amount_calculated.present? 
      self.tds_amount = tds_amount_calculated.to_f.round(2)
    else
      self.tds_amount = ((self.amount.to_f.round(2) * self.tds_percentage.to_f.round(2) ) / 100.0).round(2) if payment_type != 'tds' && tds_percentage.present?
    end
    self.status = STATUS_PAID unless PAYMENT_STATUSES.include?(self.status)
  end

  def set_before_create_fields
    self.shipx_payment_reference = DateTime.now.strftime("%y%m%d%H%M%S%6N").to_s + rand(10).to_s
    self.status = STATUS_INITIATED if system_payment_mode == "PaymentGateway"
  end

  def validate_payee_payment_account
    errors.add(:payee_payment_account,  "is mandatory for NEFT") if system_payment_mode == 'NEFT' && !payee_payment_account.present?
  end

  def validate_payor_payment_account
    errors.add(:payor_payment_account, "should be selected when available for NEFT") if system_payment_mode == 'NEFT' && payment_entity.payor_payment_accounts.present? && !payor_payment_account.present?
  end

  def validate_ledger
    errors.add(:base, "Wallet should be selected for Wallet payment mode") if system_payment_mode == 'Wallet' && !ledger.present?
    errors.add(:status, "should be paid for Wallet") if system_payment_mode == 'Wallet' && status!= 'paid'
  end

  def tds_amount_range
    errors.add(:base, "TDS amount should not be greater than total amount") if tds_amount.to_f > amount.to_f
  end

  def advance_hire_amount_range
    if payment_type == "advance_hire" && payment_entity.is_a?(Invoice)
      errors.add(:payment_type, "Advance hire is not applicable for Invoice.")
    elsif payment_type == "advance_hire" && changes.include?("amount")
      #recorded_payment = Payment.where(payment_entity_type: "TransportOrder", payment_entity_id: payment_entity.id).map(&:amount).sum.to_f
      #current_and_recorded_payment = recorded_payment + amount.to_f
      errors.add(:base, "Amount paid for advance hire should be less than advance hire charges.") if  payment_entity.advance_hire_amount > 0 && payment_entity.total_advance_paid_without_tds + (amount.to_f - tds_amount.to_f)  > payment_entity.advance_hire_amount
    end
  end

  def create_creation_event
    create_event("Payment Created", Event::CREATED)
  end

  def create_updation_event
    return unless changes.present?
    create_event("Payment Updated", Event::UPDATED)
  end

  def create_cancellation_event
    create_event("Payment Canceled", Event::CANCELED)
  end

  def create_completed_event(user = nil)
    create_event("Payment Completed", Event::COMPLETED, user)
  end

  def create_event(description, event_type, user = nil)
       self.events.build(:creator_id => user&.id.presence || self.creator.try(:id),
                      :updater_id => user&.id.presence || self.creator.try(:id),
                      :description => description,
                      :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, event_type).try(:id),
                      :occurred_at => DateTime.now)
  end 

  def validate_payment_mode
    errors.add(:base,  "Payment mode is mandatory") if payment_mode.blank?
  end

#  def credit_ledger_entry
#    return unless payment_entity.is_a?(Ledger)
#    begin
#      payment_entity.credit!("Recharged. Payment Reference: #{self.shipx_payment_reference.presence || self.id}", self.amount, self)
#    rescue Exception => e
#      errors.add(:base, e.to_s)
#    end
#  end

#  def debit_ledger_entry
#    return if payment_entity.is_a?(Ledger)
#    begin
#      payment_entity_debit!("Paid for #{payment_entity&.class&.name} #{payment_entity&.number.presence || payment_entity&.id}", self.amount, self)
#    rescue Exception => e
#      errors.add(:base, e.to_s)
#    end
#  end
end

# == Schema Information
#
# Table name: payments
#
#  id                       :integer          not null, primary key
#  payment_entity_type      :string(40)
#  payment_entity_id        :integer
#  amount                   :decimal(12, 3)
#  sequence_number          :integer
#  notes                    :string(255)
#  creator_id               :integer
#  updater_id               :integer
#  created_at               :datetime
#  updated_at               :datetime
#  payor_id                 :integer
#  payee_id                 :integer
#  payment_date             :datetime
#  payment_type             :string(20)
#  payment_mode             :string(255)
#  ref1                     :string(255)
#  ref2                     :string(255)
#  ref3                     :string(255)
#  ref1_name                :string(255)
#  ref2_name                :string(255)
#  ref3_name                :string(255)
#  payee_payment_account_id :integer
#  tds_percentage           :decimal(12, 3)
#  tds_amount               :decimal(12, 3)
#  status                   :string(20)
#  payor_published          :boolean          default(FALSE)
#  active                   :boolean          default(TRUE)
#  shipx_payment_reference  :string(30)
#  payee_published          :boolean          default(FALSE)
#  payor_payment_account_id :integer
#  ledger_id                :integer
#  system_payment_mode      :string(255)
#  tds_percentage_cc_id     :integer
#
# Indexes
#
#  index_payments_on_payee_id_and_payment_date_and_status       (payee_id,payment_date,status)
#  index_payments_on_payment_entity_type_and_payment_entity_id  (payment_entity_type,payment_entity_id)
#  index_payments_on_payor_id_and_payment_date_and_status       (payor_id,payment_date,status)
#  index_payments_on_shipx_payment_reference                    (shipx_payment_reference) UNIQUE
#
