class ConsignmentInvoice < ActiveRecord::Base
  include AdditionalRefConcern
  include ExtendedProperties
  belongs_to :lr, :inverse_of => :consignment_invoice
  before_validation :assign_shipper_id
  belongs_to :shipper, class_name: 'Company'
  has_many :analytics_jobs,            as: :entity, :dependent => :destroy


  validates_uniqueness_of :delivery_order_number, scope: [:lr_id, :invoice_number]
  ##Commenting the below after_save for the time being.
  # after_save  :update_invoice_for_lr, if: Proc.new { |x| x.invoice_number_changed? }

  validates_presence_of :invoice_number,  :if => Proc.new { |x| !invoice_number_optional? && ( x.eway_bill_number.present? || x.delivery_order_number.blank? ) }
  validates_presence_of :invoice_date,    :if => Proc.new { |x| x.invoice_number.present? }
  validates_presence_of :eway_bill_number,:if => Proc.new { |x| x.consolidate_eway_bill_number.present? }
  validate :validate_invoice_number,      :if => Proc.new { |x| (x.shipper_id_changed? || x.invoice_number_changed? || x.invoice_date_changed?) && x.shipper_id.present? && x.invoice_number.present? && x.invoice_date.present?}
  validate :validate_billable_weight,     :if => Proc.new { |x| x.weight.present? && x.volumetric_weight.present? && x.volumetric_weight.to_f > 0}
  validate :validate_cod_amount,          :if => Proc.new { |x| x.cod_amount.present? }
  validate :invoice_date_should_be_valid, :if => Proc.new { |x| x.invoice_number.present? && x.invoice_date.present? } 
  before_save :blank_expiry_date,         :if => Proc.new { |x| x.new_record? && x.send(:requires_eway_bill?) }
  validate :validate_eway_bill_status
  validate :has_valid_eway_bill_details
  before_save :set_eway_bill_status
  after_update  :extended_validation_on_update  
  after_save  :verify_eway_eligibility_and_trigger, :if => Proc.new { |x| x.eway_bill_status == EwayApi::EWAY_REQ_VERIFICATION_PENDING }
  after_save  :auto_remove_eway_holds,    unless: Proc.new { |x| x.skip_ewb_hold_removal.present? }
  after_save  :trigger_analytics_job
  after_destroy :create_delete_analytics_job

  after_destroy :skip_unprocessed_eway_apis
  configure_additional_ref [:shipper_id, :service_provider_id], 'ConsignmentInvoice', {manage_privileges: :manage_consignment_invoice_additional_ref}
  extend_properties_with :consignment_invoice_analytics_refs, default: Hash[ (1..20).map{|i| ["analytics_ref#{i}".to_sym, nil]} ], participants:  Proc.new{|ci| ci.lr.try(:participants) }


  attr_accessor :skip_lr_invoice_update, :skip_ewb_hold_removal, :force_validate

  def trigger_analytics_job
    return unless Rails.application.config.analytics_enabled && needs_analytics_trigger?
    analytics_jobs.create!(shipx_cust_id: shipx_customer.try(:id), status: AnalyticsJob::OPEN, true_entity_type: :ConsignmentInvoice)
    @analytics_job_triggered = true
  end

  def needs_analytics_trigger?
    Rails.application.config.analytics_enabled && !@analytics_job_triggered && shipx_customer.try(:analytics_enabled?)
  end

  def create_delete_analytics_job
    return unless Rails.application.config.analytics_enabled && shipx_customer.try(:analytics_enabled?)
    AnalyticsJob.create(entity_id:self.id, entity_type: self.class.name, shipx_cust_id: shipx_customer.try(:id), status: AnalyticsJob::DELETE_OPEN, true_entity_type: :ConsignmentInvoice)
  end

  def assign_shipper_id
    self.shipper_id = lr.try(:shipper_id) unless shipper_id.present?
  end

  def service_provider_id
    self.lr.service_provider_id
  end

  def shipx_customer
    return @shipx_customer if @shipx_customer.present?
    @shipx_customer = (self.lr.service_provider.try(:shipx_customer?) && self.lr.service_provider) ||
                        (self.lr.shipper.try(:shipx_customer?) && self.lr.shipper) ||
                        self.lr.service_provider.try(:shipx_customer)
  end

  def validate_billable_weight
    errors.add(:base,"Weight cannot be greater than Billable weight") if volumetric_weight.to_f > 0.0 && weight > volumetric_weight
  end

  def create_additional_ref_modified_event!(current_user=nil, notes=nil)
    return nil if notes.blank? || current_user.blank? || lr.blank?
    notes = "Product Invoice Additional References Changed : " + notes
    lr.create_additional_ref_modified_event!(current_user, notes)
  end

  def validate_invoice_number
    return unless invoice_number.present?
    if delivery_order_number.blank?
      ci = ConsignmentInvoice.where(invoice_number: self.invoice_number, delivery_order_number: nil, lr_id: self.lr_id)
      ci = ci.where('id <> ?', self.id) if self.id.present?
      errors.add(:base, "Invoice# already exists for LR") if ci.exists?
    end

    if shipper_id.present?
      ci = ConsignmentInvoice.where(shipper_id: shipper_id)
      ci = ci.where(consignment_invoices: {invoice_number: self.invoice_number})
      ci = ci.eager_load(:lr).where('transport_orders.state <> ?', Lr::CANCELED)
      ci = ci.where('lr_id <> ?', self.lr_id) if self.lr_id.present?
      ci = ci.where('consignment_invoices.id <> ?', self.id) if self.id.present?
      ci = ci.where('transport_orders.consignor_address_id = ?', self.lr.try(:consignor_address_id)) if lr.try(:invoice_number_validation_by_consignor_address?)
      if lr.try(:invoice_number_validation_by_financial_year?)
        _start, _end = shipper.current_financial_year_range(self.invoice_date)
        ci = ci.where('consignment_invoices.invoice_date BETWEEN ? AND ?', _start, _end)
      end
      if ci.exists?
        ci_number = Lr.find(ci.first.lr_id).number
        errors.add(:base, "Consignment #{ci_number} already exists for invoice number #{self.invoice_number}") 
      end
    end
  end

  def update_invoice_for_lr
    self.lr.update_invoice_number! if skip_lr_invoice_update.blank?
  end

  def self.check_duplicate_entry_of_invoice(shipper_id, in_hash, consignor_address_id=nil)
    shipper = Company.find_by_id(shipper_id)
    dup_invoices = self.where(shipper_id: shipper_id).where('consignment_invoices.invoice_number IN (?)', in_hash.keys).eager_load(:lr).where('transport_orders.state <> ?', Lr::CANCELED).all
    return false if dup_invoices.blank?
    dup_invoices = dup_invoices.select{|_ci| _ci.lr.try(:consignor_address_id) == consignor_address_id } if consignor_address_id.present? && shipper.try(:lr_invoice_number_uniqueness_by) == "Consignor Facility"
    if dup_invoices.present? && ["Shipper Financial year", "Consignor Facility Financial year"].include?(shipper&.lr_invoice_number_uniqueness_by)
      dup_invoices = dup_invoices.select do |_ci|
        _start, _end = shipper.current_financial_year_range(in_hash[_ci.invoice_number])
        _ci.invoice_date.present? && _ci.invoice_date.to_time.between?(_start, _end)
      end
    end
    return dup_invoices.present? , dup_invoices.first.lr_id
  end

  def self.check_duplicate_do_entry(shipper_id, don_array)
    self.where(shipper_id: shipper_id).where(delivery_order_number: don_array).eager_load(:lr).where('transport_orders.state <> ?', Lr::CANCELED).present?
  end

  def self.find_lrs_by_delivery_order_number(do_number)
    self.where(delivery_order_number: do_number)
  end

  def self.ids_for_extendable_eway_bills(time=Time.current)
    # Filtering only extendable eway within 24 hours to avoid calling very old ones
    # Eway bill expires at 23:59:00
    time = Time.current if time.blank?
    _curr_hr = time.strftime("%H").to_i

    if _curr_hr >= 13
      _start_date = time.beginning_of_day
      _end_date   = time.end_of_day
    elsif _curr_hr <= 11
      _start_date = time.beginning_of_day - 1.day
      _end_date   = time
    end

    ConsignmentInvoice.where(eway_bill_status: EwayApi::EWAY_REQ_VERIFIED).where('eway_bill_expiry_date BETWEEN ? AND ?', _start_date, _end_date).pluck(:id)
  end

  def exempt_eway_bill(attrs)
    _reason = CategoryCode.find_by_id(attrs["reason_code"]).try(:name)
    _notes = "Eway Bill Process exempted for invoice #{invoice_number}- #{_reason}"
    _notes += ": #{attrs['exempt_notes']}" if attrs["exempt_notes"].present?
    Lr.transaction do
      self.update_attributes!(exempt_eway_bill_process: true, eway_bill_status: nil)
      self.lr.create_general_event({description: "#{_notes}"})
    end
  end

  def undo_exempt_eway_bill(attrs)
    _reason = CategoryCode.find_by_id(attrs["reason_code"]).try(:name)
    _notes = "Eway Bill exemption removed for invoice #{invoice_number}- #{_reason}"
    _notes += ": #{attrs['exempt_notes']}" if attrs["exempt_notes"].present?
    Lr.transaction do
      self.update_attributes!(exempt_eway_bill_process: false)
      self.lr.create_general_event({description: "#{_notes}"})
    end
  end

  def can_override_eway_bill?
    !self.lr.delivered? && self.lr.eway_process_required? && !self.lr.is_eway_bill_process_exempted?
  end 

  def eway_bill_verified?
    eway_bill_status.present? && EwayApi.verified?(eway_bill_status)
  end

  def pending_eway_bill_validation?
    eway_bill_status.present? && EwayApi.validation_pending?(eway_bill_status)
  end

  def verify_eway_eligibility_and_trigger
    if requires_eway_bill?
      validate_eway_bill
    else
      mark_ewb_status_as_not_required
    end
  end

  def create_eway_record_for_extending_validity
    return unless eway_bill_expiry_date.present?
    EwayApi.create!(lr_id:            lr_id,
                    invoice_number:   invoice_number,
                    eway_bill_number: eway_bill_number,
                    api_process_type: EwayApi::API_TYPE_EXTEND_VALIDITY)
  end

  def create_eway_record_for_part_b_process
    return unless requires_eway_bill? && EwayApi.company_eligible_for_part_b_process?(lr.try(:eway_bill_process_requirement))
    EwayApi.create!(lr_id:            lr_id,
                    invoice_number:   invoice_number,
                    eway_bill_number: eway_bill_number,
                    api_process_type: EwayApi::API_TYPE_PART_B)
  end

  def create_update_location_eway_api_record(location_txt)
    return unless requires_eway_bill?
    EwayApi.create!(lr_id:               lr_id,
                    api_process_type:    EwayApi::API_TYPE_UPDATE_LOCATION,
                    invoice_number:      invoice_number,
                    eway_bill_number:    eway_bill_number,
                    last_known_location: location_txt.upcase)
  end

  def closed_for_eway_bill_processing?
    eway_bill_status == EwayApi::EWAY_CLOSED
  end

  def eway_status_humanized
    self.eway_bill_status.to_s.gsub(/^required_/,"").try(:humanize)
  end

  def auto_remove_eway_holds
    lr.remove_hold_status!({'hold_type' => ConsignmentHold::EWAY_VALIDATION_HOLD, 'remarks' => 'AutoRemoved by System'}) if lr.can_remove_eway_hold?
  end

  def mark_ewb_status_as_not_required
    self.update_attributes!(eway_bill_status: EwayApi::EWAY_NOT_REQ)
  end

  def ci_verified?
    self.eway_bill_status == EwayApi::EWAY_REQ_VERIFIED
  end

  def shipper_name
    shipper&.name
  end

  def shipper_code
    shipper&.code
  end

  def shipx_customer_id
    shipx_customer&.id
  end

  def shipx_customer_name
    shipx_customer&.name
  end

  def lr_number
    lr&.number
  end

  def display_invoice_date
    TranstechHelper.notify_date(self.invoice_date)
  end

  def display_eway_bill_expiry_date
    TranstechHelper.notify_date(self.eway_bill_expiry_date)
  end

  def is_ewb_expired?
    !exempt_eway_bill_process? && eway_bill_status.present? &&
      eway_bill_status != EwayApi::EWAY_CLOSED && eway_bill_status != EwayApi::EWAY_NOT_REQ &&
      eway_bill_expiry_date.present? && ( eway_bill_expiry_date.to_time < Time.now )
  end

  def part_b_status
    latest_part_b = EwayApi.where(invoice_number: invoice_number, eway_bill_number: eway_bill_number, api_process_type: EwayApi::API_TYPE_PART_B).last
    case latest_part_b&.api_state
    when EwayApi::STATE_PROCESSED   then 'Success'
    when EwayApi::STATE_ERROR       then 'Failure'
    when EwayApi::STATE_UNPROCESSED then 'In-Progress'
    end
  end

  def transfer_eway_ownership
    return unless requires_eway_bill?
    EwayApi.create!(lr_id:            lr_id,
                    invoice_number:   invoice_number,
                    eway_bill_number: eway_bill_number,
                    api_process_type: EwayApi::API_TYPE_UPDATE_TRANSPORTER)
  end

  def refresh_ewb_ownership
    return unless requires_eway_bill?
    self.update_attributes!(eway_bill_status: EwayApi::EWAY_REQ_VERIFICATION_PENDING, force_validate: true)
  end

  def participants
    return lr.participants
  end

  def extended_validation_on_update
    ExtensionManager.call_extension(:validate_consignment_invoice_on_update, participants, consignment_invoice: self, user: self.try(:lr).send(:get_current_user))
  end

  private

  def invoice_date_should_be_valid
    errors.add(:lr, "Future Invoice date cannot be recorded: #{invoice_date}") if self.invoice_date.to_date > Date.today
  end

  def has_valid_eway_bill_details
    errors.add(:eway_bill_status, "^Eway Bill expiry date without Eway Bill number is invalid") if eway_bill_number.blank? && eway_bill_expiry_date.present?
  end

  def blank_expiry_date
    return if ci_verified?
    self.eway_bill_expiry_date = nil
  end


  def requires_eway_bill?
    @requires_eway_bill ||= lr.try(:eway_process_required?) && !self.exempt_eway_bill_process && eway_bill_mandatory?
  end

  def skip_unprocessed_eway_apis
    EwayApi.where(lr_id: lr_id, invoice_number: invoice_number, api_state: EwayApi::STATE_UNPROCESSED).map{|ew| ew.mark_as_do_not_process }
  end

  def already_validated?
    return @already_validated unless @already_validated.nil?
    verified_eway_recs = EwayApi.where(lr_id: lr_id, invoice_number: invoice_number).
                                 where(eway_bill_number: eway_bill_number).
                                 where(api_process_type: EwayApi::API_TYPE_VALIDATE).
                                 where(api_state: EwayApi::STATE_PROCESSED)
    @already_validated = verified_eway_recs.select{|e| EwayApi.verified?(self.eway_bill_status) && e.invoice_number == self.invoice_number && e.eway_bill_number == self.eway_bill_number && self.lr_id == e.lr_id }.present?
  end

  def validate_eway_bill
    skip_unprocessed_eway_apis

    if !already_validated? || self.force_validate.present?
      EwayApi.create!(lr_id:            lr_id,
                      invoice_number:   invoice_number,
                      eway_bill_number: eway_bill_number,
                      api_process_type: EwayApi::API_TYPE_VALIDATE)
    end
  end

  def eway_bill_mandatory?
     extn_value = ExtensionManager.call_extension(:eway_bill_processing_required,  self.lr.try(:participants), ci: self) if self.lr.respond_to?(:participants) && self.lr.try(:participants).present?
     extn_value.nil? ? true : extn_value.any?
  end

  def set_eway_bill_status
    return if eway_bill_status.blank? && (lr.try(:status).nil? || Lr::DASHBOARD_STATUSES_WITHOUT_DISPATCHED.include?(lr.try(:status))) # backward compatibility
    return if eway_bill_status.present? && (EwayApi.verified?(eway_bill_status) || (EwayApi.errored?(eway_bill_status) && !exempt_eway_bill_process) )

    if requires_eway_bill? && (lr.canceled? || lr.delivered?)
      self.eway_bill_status = EwayApi::EWAY_CLOSED
    elsif requires_eway_bill?
      self.eway_bill_status = (eway_bill_number.present? && already_validated?) ? EwayApi::EWAY_REQ_VERIFIED : EwayApi::EWAY_REQ_VERIFICATION_PENDING
    else
      self.eway_bill_status = EwayApi::EWAY_NOT_REQ
    end
  end

  def validate_eway_bill_status
    set_eway_bill_status
    return if eway_bill_status.blank? || EwayApi.valid_status?(eway_bill_status)
    errors.add(:eway_bill_status, "^Invalid EWay Bill Status")
  end

  def validate_cod_amount
    errors.add(:cod_amount, "^COD Amount should not be more then Invoice Value") if cod_amount.to_f > invoice_value.to_f
  end

  def invoice_number_optional?
    TranstechHelper.operational_parameter_for(self.shipx_customer_id, :ewb_allowed_without_invoice_number).present?
  end

end
# == Schema Information
#
# Table name: consignment_invoices
#
#  id                           :integer          not null, primary key
#  lr_id                        :integer
#  delivery_order_number        :string(255)
#  shipper_id                   :integer
#  invoice_number               :string(255)
#  invoice_date                 :date
#  creator_id                   :integer
#  updater_id                   :integer
#  created_at                   :datetime
#  updated_at                   :datetime
#  invoice_value                :decimal(12, 3)
#  eway_bill_number             :string(255)
#  consolidate_eway_bill_number :string(255)
#  eway_bill_expiry_date        :datetime
#  added_by                     :string(10)
#  weight                       :decimal(12, 3)
#  weight_measure               :string(15)
#  volumetric_weight            :decimal(12, 3)
#  volumetric_weight_measure    :string(15)
#  cod_amount                   :decimal(12, 3)
#  pickable_units               :decimal(12, 3)
#  eway_bill_status             :string(255)
#  exempt_eway_bill_process     :boolean          default(FALSE)
#  ewb_owner_name               :string(255)
#  ewb_owner_id                 :integer
#
# Indexes
#
#  index_consignment_invoices_on_eway_bill_expiry_date  (eway_bill_expiry_date)
#  index_consignment_invoices_on_eway_bill_status       (eway_bill_status)
#

#
