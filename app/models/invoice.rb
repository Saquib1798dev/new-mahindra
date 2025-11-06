require 'zip'
require 'memoist'
class Invoice < ActiveRecord::Base
  extend Memoist
  # extend ActiveSupport::Memoizable
  include ExtendedProperties
  include Notifiable
  include AdditionalRefConcern
  include WithScopeConcern
  
  # stampable
  belongs_to                  :customer,           :class_name => 'Company',  :foreign_key => :customer_id
  belongs_to                  :vendor,             :class_name => 'Company',  :foreign_key => :vendor_id
  belongs_to                  :shipper,            :class_name => 'Company',  :foreign_key => :shipper_id
  belongs_to                  :customer_facility,  :class_name => 'Facility', :foreign_key => :customer_facility_id
  belongs_to                  :vendor_facility,    :class_name => 'Facility', :foreign_key => :vendor_facility_id
  belongs_to                  :provided_service_option
  belongs_to                  :invoice_provided_service_option, :class_name => 'ProvidedServiceOption', :foreign_key => :override_pso_id
  has_many                    :transport_orders
  # has_many                    :transport_orders_with_charges, :include => [:charge_line_items, :payments], :class_name => 'TransportOrder'
  has_many :transport_orders_with_charges, class_name: 'TransportOrder'
  scope :with_charges_and_payments, -> {
    includes(transport_orders_with_charges: [:charge_line_items, :payments])
  }
  has_many                    :supplementary_service_orders,   :as => :provided_for, :dependent => :destroy
  has_many                    :current_provision_details,  through: :transport_orders, source: :current_provision_detail
  has_many                    :message_details,            :as => :messageable
  has_many                    :attachments,     :as => :attachable,       :dependent => :destroy, :class_name => '::Attachment'
  has_many                    :invoice_charge_line_items
  belongs_to                  :credit_ledger,   :class_name => 'Ledger', :foreign_key => :credit_ledger_id
  has_many                    :ledger_entries, as: :ledger_entry_entity, dependent: :destroy
  has_many                    :payments,        :as => :payment_entity,   :dependent => :destroy
  has_many                    :events,          :as => :eventable,  :dependent => :destroy
  has_many                    :pcs_events, -> { where(eventable_type: 'Invoice', event_type: Event::PHYSICAL_COPY_SUBMITTED)}, class_name: 'Event', foreign_key: 'eventable_id'
  has_many                    :pod_zip_attachment, -> { where(document_type: Attachment::POD_ZIP_DOCUMENT_TYPE)}, class_name: 'Attachment', foreign_key: 'attachable_id'
  has_many                    :transport_orders_revision_request_headers, through: :transport_orders, source: :revision_request_headers
  has_many                    :pending_revisions,-> { where("ct_tasks.status <> '#{Ct::Task::CLOSED}'")}, through: :transport_orders_revision_request_headers, source: :ct_tasks
  has_many                    :ct_tasks, class_name: "Ct::Task", as: :trackable, dependent: :destroy
  has_many                    :holds, as: :entityable, dependent: :destroy

  # multiple AttachedVehicleOrder, one for each attached vehicle
  # invoiced in this billing period
  has_many :attached_vehicle_orders


  has_many                    :analytics_jobs,            as: :entity, :dependent => :destroy
  belongs_to                  :transport_order_contract,      :class_name => 'Contract',  :foreign_key => :transport_order_contract_id
  has_many                    :transport_order_contracts,     :class_name => 'Contract',  through: :transport_orders, source: :contract
  attr_accessor               :contract_id, :reason_code_id, :notes, :number_generated, :customer_ref_generated, :skip_recompute_tax
  IN_PROGRESS                 = 'in_progress'
  PREPARED                    = 'prepared'
  PENDING_APPROVAL            = 'pending_approval'
  REJECTED                    = 'rejected'
  SUBMITTED                   = 'submitted'
  CLOSED                      = 'closed'
  CANCELED                    = 'canceled'
  CANCEL_REQUESTED            = 'cancel_requested'
  PENDING                     = 'pending'
  NOT_REQUIRED                = 'not_required'
  STATUSES                    = [IN_PROGRESS, PREPARED, PENDING_APPROVAL, REJECTED, SUBMITTED, CLOSED, CANCELED]
  REQUESTED                   = 'requested'
  EINVOICE_STATUSES           = [REQUESTED, PENDING, SUBMITTED, REJECTED, CANCEL_REQUESTED, CANCELED]
  EINVOICE_PROCESSING_STATUSES= [REQUESTED, PENDING, SUBMITTED, CANCEL_REQUESTED]
  DASHBOARD_STATUS_ARRAY      = STATUSES - [CLOSED, CANCELED]
#  DASHBOARD_STATUSES          = DASHBOARD_STATUS_ARRAY.map { |e| "'#{e}'" }.join(",")
  CUSTOMER_DASHBOARD_STATUSES = [SUBMITTED,CLOSED]
  DASHBOARD_UNSUBMITTED_STATUS_ARRAY = STATUSES - [CLOSED, CANCELED, SUBMITTED]

  MAKER_AUTO                  = 'auto'
  MAKER_MANUAL                = 'manual'
  MAKERS                      = [MAKER_AUTO, MAKER_MANUAL]

  INVOICE_CYCLE_FORTNIGHTLY   = 'fortnightly'
  INVOICE_CYCLE_MONTHLY       = 'monthly'
  INVOICE_CYCLE_NONE          = 'none'
  POD_SUBMITTED               = 'pod_submitted'
  VALID_INVOICE_CYCLES        = [INVOICE_CYCLE_NONE, INVOICE_CYCLE_FORTNIGHTLY, INVOICE_CYCLE_MONTHLY]

  INVOICE_TYPE_STANDARD       = 'standard'
  INVOICE_TYPE_POSITIVE_NOTE  = 'positive_note'
  INVOICE_TYPE_NEGATIVE_NOTE  = 'negative_note'
  INVOICE_TYPES               = [INVOICE_TYPE_STANDARD, INVOICE_TYPE_POSITIVE_NOTE, INVOICE_TYPE_NEGATIVE_NOTE]
  INVOICE_CREDIT_DEBIT_TYPES  = [INVOICE_TYPE_POSITIVE_NOTE, INVOICE_TYPE_NEGATIVE_NOTE]


  before_validation           :set_defaults, :on => :create
  before_validation           :set_references, if: Proc.new { |inv| inv.status_changed? && [Invoice::SUBMITTED, Invoice::PREPARED].include?(inv.status) }
  before_update               :create_attributes_modified_event
  before_update               :set_invoice_due_date, if: Proc.new { |inv| inv.invoice_date_changed? || inv.payment_terms_changed? }
  before_update               :assign_gst_number, :if => Proc.new { |inv|  (['vendor_facility_id','customer_facility_id'] & inv.changed).present? }
  after_save                  :recompute_tax, :if => Proc.new { |inv| (['invoice_date', 'vendor_facility_id', 'customer_facility_id','override_pso_id','tax_exempt'] & inv.changed).present? }
  after_save                  :trigger_analytics_job_for_analytics_invoice
  after_destroy               :create_delete_analytics_job
  before_create               :set_payment_terms
  validates_inclusion_of      :status,  :in => STATUSES
  validates_inclusion_of      :maker,  :in => MAKERS
  validates_presence_of       :invoice_date
  validates_presence_of       :credit_or_debit_reason_code, :if => Proc.new{|inv| Invoice::INVOICE_CREDIT_DEBIT_TYPES.include? inv.invoice_type}
  validates_presence_of       :provided_service_option_id, :if => Proc.new{|inv| Invoice::INVOICE_CREDIT_DEBIT_TYPES.include? inv.invoice_type}
  before_validation           :strip_whitespace_number, :if => Proc.new{|inv| inv.is_equivalent_invoice?}
  validates_presence_of       :number, :message => "^Invoice# is Mandatory", :if => Proc.new{|inv| inv.is_equivalent_invoice?  }
#  validate                    :valid_invoice_date? # disabling this for timebeing. Cause more issues than value
  validate                    :has_valid_pin?
  validate                    :check_for_valid_gst_number?
  validate                    :check_reference_uniqueness
  validate                    :credit_debit_service_and_reasoncode, :if => Proc.new{|inv| inv&.provided_service&.is_credit_debit_note_service}
  validate                    :equivalent_invoice_reference_uniqueness, :if => Proc.new{|inv| inv.is_equivalent_invoice? }
  validate                    :validate_hold_facility_on_submit, if: Proc.new { |inv| inv.status_changed? && inv.status == Invoice::SUBMITTED }
  validate                    :extended_validation_on_submit, if: Proc.new { |inv| inv.status_changed? && inv.status == Invoice::SUBMITTED }
  validate                    :has_city_and_state_present?, if: Proc.new{ |inv| inv.overridden_address? }

  extend_properties_with      :invoice_extended_properties, default: { extn_can_print: true }, participants: :participants
  extend_properties_with      :einvoice_extended_properties, default: { extn_can_post_einvoice: true }, participants: :participants
 
  configure_additional_ref    [:vendor_id, :customer_id], 'Invoice', {manage_privileges: :manage_invoice_additional_ref}
  acts_as_xapian              :texts =>  [:status, :vendor_invoice_number, :customer_ref_number, :invoice_facility_group, :billing_cycle_code,
                                          :invoice_group, :shipx_reference, :vendor_name, :customer_name, :shipper_name,
                                          :vendor_code, :customer_code, :shipper_code, :published_to_vendor, :published_to_customer],
                              :terms => [[:vendor_id_to_s, 'S', 'sender'],
                                         [:shipper_id_to_s, 'C', 'customer'],
                                         [:customer_id_to_s, 'R', 'recipient']
                                        ]

  include StateMethods
  define_state_methods   STATUSES, :status

  [:vendor, :customer, :shipper, :vendor_facility, :customer_facility].each do |entity|
    define_method("#{entity}_name") { send(entity).try(:name) } unless entity == :customer
    define_method("#{entity}_code") { send(entity).try(:code) }
    define_method("#{entity}_id_to_s") { send(entity).try(:id).try(&:to_s) }
  end

  def customer_name
    customer&.is_consumer? ?  transport_orders&.first&.customer_name_for_invoice  : customer&.name
  end

  def actual_bill_to_customer
    customer&.is_consumer? ?  shipper : customer
  end

  def eligible_customer_facility_list
    facilities = []
    _customer = customer.presence || shipper
    facilities = _customer.facilities.select(&:is_invoice_facility?) if _customer.presence
    facilities += [customer_facility] if customer_facility.present? && !facilities.include?(customer_facility)
    facilities.map { |f| [f.show_name_with_gst_number(nil), f.id] }.selectify("Customer's Facility")
  end

  [:vendor_facility, :customer_facility].each do |entity|
    define_method("#{entity}_description") { send(entity).try(:print_name) }
  end

  def published_to_vendor
    publish_to_vendor ? 'published_to_vendor' : 'not_published_to_vendor'
  end

  def published_to_customer
    publish_to_customer ? 'published_to_customer' : 'not_published_to_customer'
  end

  def can_submit_invoice?(updated_invoice_date = nil)
    _invoice_date = updated_invoice_date.try(:to_time).try(:localtime).presence || invoice_date
    return _invoice_date <= Date.current
  end

  def is_valid_for_short_term_credit?
    return true if (submitted? || prepared?) && (to_pay? || prepaid?) && !credit_ledger.present? && total_balance_payable.to_f > 0.0
  end

  def is_valid_for_creating_credit_or_debit_notes?
    return true if (submitted? || closed?) && invoice_type != INTERNAL
  end 

  def has_city_and_state_present?
    errors.add(:base, "City, State and Pincode are mandatory") if self.invoice_city.blank? || self.invoice_state.blank? || self.invoice_pincode.blank?
  end

  def has_lr_outsourced_to?(company_id)
    return false if company_id.blank?
    lr = self.transport_orders.where(type: 'Lr').first
    lr&.outsourced? && lr.outsourced_lr_service_provider_id == company_id
  end

  def submit!(current_company=nil,attrs={})
    Invoice.shipx_transaction do
      begin
	current_company = Company.find_by_id(current_company) unless current_company.is_a?(Company)
        attrs = {} if attrs.blank?
        raise ShipxException.new("Revision is Pending, Unable to submit Invoice", self) if revision_pending?
        raise ShipxException.new("Invoice date cannot be greater than current date.", self) unless can_submit_invoice?(attrs[:invoice_date].presence)
        if self.read_attribute(:customer_gst_number).present? && !is_equivalent_invoice?
          raise ShipxException.new("Invalid Customer GST Number.", self) unless TranstechHelper.valid_gst_number?(self.read_attribute(:customer_gst_number))
        end
        if self.read_attribute(:vendor_gst_number).present? && !is_equivalent_invoice?
          raise ShipxException.new("Invalid Vendor GST Number.", self) unless TranstechHelper.valid_gst_number?(self.read_attribute(:vendor_gst_number))
        end
        raise ShipxException.new("Books closed till #{self.vendor.customer_book_closure_date}", self) if !is_equivalent_invoice? && !check_book_closure_date?
        create_invoice_lines if !prepared?
        self.status = auto_approval?(current_company) ? SUBMITTED : PENDING_APPROVAL
        self.submitted_at = attrs[:occurred_at].presence || Time.current
        self.invoice_date = attrs[:invoice_date] if attrs.present? && attrs[:invoice_date].present? 
        self.submission_notes = attrs[:additional_notes].presence
        self.total_charge = nil
        self.e_invoice_status = e_invoice_required ? nil : NOT_REQUIRED
        generate_invoice_event!(attrs.merge({event_type: Event::SUBMITTED, description: attrs[:additional_notes].presence ? "Invoice Submitted"+" ( #{attrs[:additional_notes]} ) " : "Invoice Submitted"}).except(:additional_notes))
        if SidekiqWorker.is_worker_active?(SetTotalChargeWorker)
          Rails.logger.info("Invoice---submit!---SetTotalChargeWorker---")
          SetTotalChargeWorker.perform_async(self.id)
        else
          Rails.logger.info("Invoice---submit!---DelayedJob---")
          self.send_later(:set_total_charge)
        end
        save!
      rescue Exception => e
        self.errors.add(:base, e.message)
        raise e
      end
    end
  end

  def update_invoice_dates!(attrs= {})
    return if attrs.blank? || attrs[:invoice_date].blank?
    Invoice.shipx_transaction do 
      from_invoice_date = self.invoice_date
      self.update_attributes!({invoice_date: attrs[:invoice_date]})
      generate_invoice_event!({event_type: Event::GENERAL, description: "Invoice Date Updated from #{from_invoice_date&.strftime('%d-%b-%Y')} to #{self.invoice_date&.strftime('%d-%b-%Y')}"})
    end

  end

  def unpublish_to_customer
    return false unless submitted?
    Invoice.shipx_transaction do 
      self.update_attributes!({publish_to_customer: false})
      generate_invoice_event!({event_type: Event::GENERAL, description: "Invoice Unpublished to Customer"})
    end
  end

  def unpublish_to_vendor
    return false unless submitted?
    Invoice.shipx_transaction do 
      self.update_attributes!({publish_to_vendor: false})
      generate_invoice_event!({event_type: Event::GENERAL, description: "Invoice Unpublished to Vendor"})
    end
  end

  def set_total_charge
    return unless submitted?
    self.total_charge = nil
    self.total_charge = total_charge_summary.to_f
    save!
  end

  def approve!
    raise ShipxException.new("Invoice not submitted for approval", self) unless pending_approval?
    Invoice.shipx_transaction do
      self.status = SUBMITTED
      generate_invoice_event!({event_type: Event::APPROVED, description: "Invoice Approved"})
      save!
    end
  end

  def update_invoice_reference
    Invoice.transaction do
      _next_number = self.try(:next_number)
      self.update_attributes!(number: _next_number)
    end
  end

  def update_vendor_invoice_reference
    Invoice.transaction do
      _next_customer_ref = self.try(:next_customer_ref)
      self.update_attributes!(customer_ref_number: _next_customer_ref)
    end
  end

  def service_order_display_string
    "Invoice: #{number.presence || id}"
  end

  def transport_order_reference
    "Invoice #{number}"
  end

  def reject!(attrs={})
    attrs = {} if attrs.blank?
    raise ShipxException.new("Invoice not submitted for approval", self) unless pending_approval?
    Invoice.shipx_transaction do
      self.rejection_notes = attrs[:rejection_notes]
      self.status = REJECTED
      generate_invoice_event!({event_type: Event::REJECTED, description: self.rejection_notes.presence || "Invoice Rejected"})
      save!
    end
  end

  def prepare!
    return true unless in_progress?
    Invoice.shipx_transaction do 
      create_invoice_lines
      self.status = PREPARED
      generate_invoice_event!({event_type: Event::PREPARED, description: "Invoice Prepared"})
      save!
    end
  end

  def close!(current_user,invoice_type)
    return false unless submitted?
    Invoice.shipx_transaction do 
      self.status = CLOSED
      generate_invoice_event!({event_type: Event::CLOSED, description: "Invoice Closed"})
      save!
      close_pods(current_user) if invoice_type == "customer"
    end
  end

  def close_pods(current_user)
    pods = pod_transport_orders.map{|_to| _to.respond_to?(:pod) && _to.pod}.reject { |e| e.present? && e.closed?  } 
    return if pods.blank?
    
    pods.each do |pod|
      if !pod.nil?
        pod.update_attributes!(status: Pod::CLOSED, closed_date: Time.now)
        pod.lr.create_pod_events(pod,current_user.id,current_user.try(:facility),Pod::CLOSED)
      end
    end
  end

  def cancel!(attrs)
      return false unless can_cancel_invoice?
      Invoice.shipx_transaction do
        transport_orders.each do |tr|
          tr.update_attributes!(invoice_id: nil)
          tr.generate_invoice_offline
        end
      self.status = CANCELED
      _description = CategoryCode.where(id: attrs[:reason_code_id]).last.name if attrs[:reason_code_id].present?
      _description = "#{_description}:  #{attrs[:notes]}" if _description.present? && attrs[:notes].present?
      _description = notes if !_description.present?
      description = "Invoice Canceled. (#{_description})"
      generate_invoice_event!({event_type: Event::CANCELED, description: description })
      ct_tasks.where(status: Ct::Task::OPEN).all.map(&:close!)
      payments.select(&:active?).map(&:cancel!)

      delete_credit_or_debit_sso if invoice_type == INVOICE_TYPE_NEGATIVE_NOTE
      save!
      end
  end

  def delete_credit_or_debit_sso 
    Invoice.shipx_transaction do
      transport_orders.each do |tr|
        tr.update_attributes!(invoice_id: nil)
        tr.supplementary_service_order.delete
      end
    end
  end

  def revise(user=nil, force=false)
    return false if !force && !can_revise?
    return if e_invoice_status.to_s.in?(EINVOICE_PROCESSING_STATUSES)
    Invoice.shipx_transaction do 
      self.update_attributes!({status: PREPARED, publish_to_vendor: false, publish_to_customer: false, total_charge: nil, submission_notes: nil, e_invoice_status: nil})
      generate_invoice_event!({creator: user.try(:id), event_type: Event::REVISE, description: "Invoice Revised ( Total charge was #{total_charge.to_f} )"})
    end
  end

  def request_revise(force=false)
    return false unless can_revise?
    Invoice.shipx_transaction do 
      if ExtensionManager.extensions_implemented?(:invoice_request_revise, participants)
        if ExtensionManager.call_extension(:invoice_request_revise, participants, invoice: self).try(:last)
          self.update_attributes!({status: PREPARED, publish_to_vendor: false, publish_to_customer: false, total_charge: nil, submission_notes: nil, e_invoice_status: nil})
          generate_invoice_event!({event_type: Event::REVISE, description: "Invoice revised ( Total charge was #{total_charge.to_f} )"})
        else
          generate_invoice_event!({event_type: Event::REQUEST_REVISE, description: "Invoice Request Failed"})
        end
      else
        generate_invoice_event!({event_type: Event::REQUEST_REVISE, description: ""})
      end
    end
  end

  def generate_invoice_event!(attrs={})
    self.events.build(:event_type => attrs[:event_type].presence || Event::GENERAL,
                      :description => attrs[:description].presence || nil,
                      :event_location_facility_id => attrs[:event_location_facility_id].presence || nil,
                      :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, attrs[:event_type].presence || Event::GENERAL).try(:id),
                      :reported_by => attrs[:reported_by].presence || nil, 
                      :creator_id => attrs[:creator].presence || nil,
                      :occurred_at => attrs[:occurred_at].presence || Time.current).save!
  end

  def printable?(current_user, invoice_type)
    extn_can_print && (submitted? || closed? && (current_user.has_privilege?(:can_print_invoice) && ((invoice_type == CUSTOMER && current_user.has_privilege?(:view_customer_invoices)) || (invoice_type == VENDOR && current_user.has_privilege?(:view_vendor_invoices)) || (invoice_type == INTERNAL && current_user.has_privilege?(:view_internal_invoices)) )) )
  end

  def can_post_einvoice?
    submitted? && number.present? && e_invoice_required
  end

  def e_invoice_required
    e_invoice_impl_klass.present? && extn_can_post_einvoice
  end

  def b2c_invoice?
    customer_gst_number.blank?
  end

  def bill_to_sez?
    customer_facility.present? ? customer_facility.is_sez? : false
  end


  def invoice_transaction_type
    return service_tax.to_f == 0.0  ? "SEZWOP" : "SEZWP" if bill_to_sez?
    b2c_invoice? ? "B2C" : "B2B"
  end

  def process_e_invoice(status, current_user=nil)
    return false unless submitted? && e_invoice_impl_klass.present?
    Invoice.shipx_transaction do 
      self.lock!
      if e_invoice_status == Invoice::SUBMITTED && status == Invoice::CANCEL_REQUESTED && e_invoice_number.present?
        self.update_attributes(e_invoice_status: status)
        generate_invoice_event!({description: "E-Invoice Cancel Requested", reported_by: current_user.try(:name), creator: current_user.try(:id)})
        if SidekiqWorker.is_worker_active?(CancelEInvoiceWorker)
          Rails.logger.info("Invoice---process_e_invoice---CancelEInvoiceWorker---")
          CancelEInvoiceWorker.perform_async(self.id)
        else
          Rails.logger.info("Invoice---process_e_invoice---DelayedJob---")
          self.send_later(:cancel_e_invoice)
        end
      elsif status == Invoice::REQUESTED && !e_invoice_status.in?(Invoice::EINVOICE_PROCESSING_STATUSES) && e_invoice_number.blank?
        self.update_attributes(e_invoice_status: status)
        generate_invoice_event!({description: "E-Invoice Submit Requested", reported_by: current_user.try(:name), creator: current_user.try(:id)})
        if SidekiqWorker.is_worker_active?(PostEInvoiceWorker)
          Rails.logger.info("Invoice---process_e_invoice---PostEInvoiceWorker---")
          PostEInvoiceWorker.perform_async(self.id)
        else
          Rails.logger.info("Invoice---process_e_invoice---DelayedJob---")
          self.send_later(:post_e_invoice)
        end
      end
    end
  end

  def e_invoice_impl_klass
    e_invoice_impl_klass = vendor.try(:e_invoice_integration_impl)
  end

  def can_digitally_sign?
     submitted? && digital_signature_adapter.can_digitally_sign?(Invoice.class_name&.downcase) if digital_signature_adapter.respond_to?(:can_digitally_sign?)
  end

  def digital_certificate_file_name
    digital_signature_adapter.digital_certificate_file_name if digital_signature_adapter.respond_to?(:digital_certificate_file_name)
  end

  def post_e_invoice
    e_invoice_impl_klass.present? && e_invoice_impl_klass.new(self).post_e_invoice
  end

  def cancel_e_invoice
    e_invoice_impl_klass.present? && e_invoice_impl_klass.new(self).cancel_e_invoice
  end

  def cancel_e_invoice_allowed?
    e_invoice_impl_klass.present? && e_invoice_impl_klass.new(self).cancel_allowed?
  end

  def proforma_printable?(current_user, invoice_type)
   extn_can_print && (to_pay? || prepaid? || (prepared? && current_user.has_privilege?(:can_print_invoice) && ((invoice_type == CUSTOMER && current_user.has_privilege?(:view_customer_invoices)) || (invoice_type == VENDOR && current_user.has_privilege?(:view_vendor_invoices)) || (invoice_type == INTERNAL && current_user.has_privilege?(:view_internal_invoices)) )) )
  end

  def exported?
    pending_approval? || submitted? || closed?
  end

  def submittable?
    prepared? || rejected? || (is_equivalent_invoice? && !submitted? && !closed?) 
  end

  def revision_pending?
    pending_revisions.present?
  end

  def received_pod?
    pod_transport_orders.detect{|_to| _to.respond_to?(:pod) && _to.pod.present?}
  end

  def editable?
    in_progress? || prepared? || rejected?
  end

  def can_record_event?
    in_progress? || prepared? || rejected? || submitted?
  end

  def can_revise?
    submitted? && !e_invoice_status.to_s.in?(EINVOICE_PROCESSING_STATUSES) && !publish_to_customer && !publish_to_vendor
  end

  def can_be_revised_by?(company)
    can_revise? && company.present? && company.shipx_customer? 
  end

  def can_export_file?
    pending_approval? || submitted? || closed?
  end

  def export_required?(company=nil)
    _template = export_template(company)
    _template.present?
  end

  def export_xml(company=nil)
    _template = export_template(company)
    return unless _template.present?

    invoice_methods = [:shipx_reference, :vendor_invoice_number, :customer_id, :shipper_id, :vendor_id, :customer_facility_id, :vendor_facility_id, :invoice_date, :due_date, :total_charge, :id,
                       :first_transport_order_vehicle_number, :first_transport_order_driver_name]

    xml = to_xml(:only => {}, :methods => invoice_methods) do |ele_root|
            ele_root.tag! "total-advance-paid", total_advance_paid, :type => 'float' if show_advance_paid?

            {}.to_xml(:builder => ele_root, :skip_instruct => true, :root=>'charges') do |ele_charges|
              charges.each { |k, v| v.to_xml(:builder => ele_charges, :skip_instruct => true, :root => 'charge') }
            end
          end

    ShipX::Xslt.new(_template).apply_to(xml) if xml.present?
  end

  def export_file_name
    "#{self.id}.xml"
  end

  def vendor_invoice_number
    self.number.to_s
  end

  def shipx_reference
    self.id
  end

  def submitted_date
    submitted_at if submitted?
  end

  # old charges code
  def charges_old
    return @charges unless @charges.nil?
    @charges = Hash.new.tap do |charges_hash|
                 transport_orders_with_charges.each do |to|
                   to.get_charge_line_items.map do |cl|
                     add_to_charges(charges_hash, cl.description, cl.total_charge, cl.is_tax_line?) if cl.total_charge.to_f != 0
                   end
                 end

                 invoice_charge_line_items.each { |cl| add_invoice_charge_line_to_charges(charges_hash, cl) }
               end.sort_by{|k,v| v[:is_tax_line].to_s}.to_h
    @charges.each{ |k, v| v[:amount] = v[:amount].to_f.round(2) }
    @charges
  end

  #new charges code remove the trip_order when company group id present?
  def charges
    return @charges unless @charges.nil?

    rejected_trip_orders_count = 0

    @charges = Hash.new.tap do |charges_hash|
      transport_orders_with_charges.each do |to|
        # Skip TripOrders with original_shipper_group_id present
        if to.is_a?(TripOrder)
          group_id = to.contract&.original_shipper_group_id
          if group_id.present?
            rejected_trip_orders_count += 1
            Rails.logger.info("Skipping TripOrder ID #{to.id}, Contract ID #{to.contract&.id}, Group ID #{group_id}")
            next
          end
        end

        to.get_charge_line_items.each do |cl|
          add_to_charges(charges_hash, cl.description, cl.total_charge, cl.is_tax_line?) if cl.total_charge.to_f != 0
        end
      end

      invoice_charge_line_items.each do |cl|
        add_invoice_charge_line_to_charges(charges_hash, cl)
      end
    end.sort_by { |k, v| v[:is_tax_line].to_s }.to_h

    @charges.each { |k, v| v[:amount] = v[:amount].to_f.round(2) }

    Rails.logger.info("Total TripOrders rejected from charge computation: #{rejected_trip_orders_count}")
    Rails.logger.info("Total charges #{@charges.inspect}")
    @charges
  end

  def freight_charge
    charges[RatingRule::FREIGHT_CHARGE] && charges[RatingRule::FREIGHT_CHARGE][:amount]
  end

  def service_tax
    charges.map { |k, v| v[:amount] if v[:is_tax_line].present? }.compact.sum
  end

  def igst_amount
    charges[RatingRule::IGST_TAX].try(:[], :amount)
  end

  def cgst_amount
    charges[RatingRule::CGST_TAX].try(:[], :amount)
  end

  def sgst_amount
    charges[RatingRule::SGST_TAX].try(:[], :amount)
  end

  def utgst_amount
    charges[RatingRule::UTGST_TAX].try(:[], :amount)
  end

  def other_charge
    (total_charge.to_f - freight_charge.to_f - service_tax.to_f).round(2)
  end

  def other_charge_types
    charges.reject { |k, v| v[:is_tax_line].present? || k == RatingRule::FREIGHT_CHARGE }.keys.sort
  end

  def tax_charge_types
    charges.select { |k, v| v[:is_tax_line].present? }.keys.sort
  end
  
  def total_charge
    @total_charge ||= (read_attribute(:total_charge).to_f > 0 ? read_attribute(:total_charge) : charges.values.map { |charge| charge[:amount] }.sum).to_f.round(2)
  end

  def total_invoice_amount
    @total_invoice_amount = (total_charge - service_tax).to_f.round(2)
  end

  def total_tds_paid
    @total_tds_paid ||= recorded_payments.map(&:tds_amount).compact.sum.round(2) +
      transport_orders_with_charges.map(&:own_tds_paid).compact.sum.round(2)
  end

  def total_tds_paid_percentage
    return 0.00 if total_charge.to_f == 0.0 || total_tds_paid.to_f == 0.0
    @total_tds_paid_percentage ||= ((total_tds_paid.to_f/total_invoice_amount.to_f) * 100.0).round(2)
  end

  def total_advance_paid_without_tds
    @total_advance_paid_without_tds ||= (total_advance_paid.to_f - total_tds_paid.to_f).round(2)
  end
  

  def total_charge_summary
    _total_charge = read_attribute(:total_charge)
    return _total_charge if _total_charge.to_f > 0
    to_charges = Invoice.find_by_sql(["Select sum(total_charge) 'sum' from transport_orders where invoice_id = ?", id])
    invoice_level_charges = Invoice.find_by_sql(["Select sum(additional_charge + tax_amount) 'sum' from invoice_charge_line_items where invoice_id = ?", id])
    [to_charges, invoice_level_charges].map { |s| s.first.sum.to_f }.sum.round(2)
  end

  def total_advance_paid
    total_payment_recorded
  end

#  def actual_total_advance_paid
#    total_payment_completed
#  end

  def total_balance_payable
    total_charge.to_f - total_payment_recorded.to_f
  end

  def total_cash_payment_amount
    @total_cash_payment_amount ||= recorded_payments_for("Cash").map(&:amount).compact.sum.to_f.round(2) +
      transport_orders_with_charges.map { |to| to.recorded_payments_for("Cash").map(&:amount) }.flatten.sum.to_f.round(2)
  end

  def total_fuel_card_payment_amount
    @total_fuel_card_payment_amount ||= recorded_payments_for("Fuel Card").map(&:amount).compact.sum.to_f.round(2) +
      transport_orders_with_charges.map { |to| to.recorded_payments_for("Fuel Card").map(&:amount) }.flatten.sum.to_f.round(2)
  end

  def single_bill?
    return @single_bill unless @single_bill.nil?
    @single_bill = transport_orders.size == 1
  end

  def recorded_payments
    payments.select{ |p| p.active? && p.id }
  end

  def completed_payments
    recorded_payments.select(&:paid?)
  end

  def recorded_payments_for(payment_mode)
    recorded_payments.select { |p| p.system_payment_mode == payment_mode }
  end

  def completed_payments_for(payment_mode)
    completed_payments.select { |p| p.system_payment_mode == payment_mode }
  end

  def own_payment_recorded
    recorded_payments.map(&:amount).map(&:to_f).sum.round(2)
  end

  def own_payment_completed
    completed_payments.map(&:amount).map(&:to_f).sum.round(2)
  end

  def count_of_transport_orders
    transport_order_types = transport_orders.map{|a| a.type }
    transport_order_types_with_count = Hash.new(0)
    transport_order_types.each{|a| transport_order_types_with_count.store( a, transport_order_types_with_count[a]+1)}
    transport_order_types_with_count
  end
  
  def transport_orders_payment_recorded
    transport_orders_with_charges.map(&:own_payment_recorded).map(&:to_f).sum.round(2)
  end

  def transport_orders_payment_completed
    transport_orders_with_charges.map(&:own_payment_completed).map(&:to_f).sum.round(2)
  end

  def total_payment_recorded
    @total_payment_recorded ||= own_payment_recorded + transport_orders_payment_recorded
  end

  def total_payment_completed
    @total_payment_completed ||= own_payment_completed + transport_orders_payment_completed
  end

  def balance_payment_to_be_completed
    total_charge.to_f - total_payment_completed.to_f
  end

  def total_payment_in_process
    total_payment_recorded.to_f - total_payment_completed.to_f
  end

  def show_advance_paid?
    (shipper.is_payment_enabled? || customer&.is_payment_enabled?) && total_advance_paid > 0
  end

  def minimum_charges
    return [] unless vendor && customer
    vendor.invoice_minimum_charges_for(customer_id, vendor_facility_id) 
  end

  def edit_charges?
    editable? && !in_progress?
  end

  def allowed_charge_types_list
    allowed_charge_types.map { |ct| [ChargeHelperMethods.display_description(ct), ct] }
  end

  def update_invoice_charge_line_item(hash)
    Invoice.shipx_transaction do 
      invoice_charge_line_items.find(hash[:id]).tap do |cl|
        cl.additional_charge = hash[:additional_charge]
        cl.save!
        @charges = nil
        true
      end
    end
  end

  def create_invoice_charge_line_item(hash)
    Invoice.shipx_transaction do 
      invoice_charge_line_items.create!(hash) 
      @charges = nil
      true
    end
  end

  # def transport_orders_with_charges
  #   transport_orders.includes(:charge_line_items, :payments)
  # end

  # This one we can destroy after some time by senthil
  def self.fetch_or_create(service_provider, shipper, billing_cycle_code, invoice_group, invoice_facility_group, invoice_date, invoice_due_date, maker)
    opts = { vendor_id: service_provider.id, customer_id: shipper.id, billing_cycle_code: billing_cycle_code,
      invoice_group: invoice_group, invoice_facility_group: invoice_facility_group, invoice_date: invoice_date.to_time(:local),
      status: IN_PROGRESS, maker: maker }
    Invoice.where(opts).first.presence || Invoice.create!(opts.merge({due_date: invoice_due_date}))
  end

  #Search Invoice
  def self.search_related_invoices(current_user,q,invoice_type)
    conditions = "(invoices.id =? OR invoices.number=?)"
    values = [q.to_i,q]
    if !current_user.admin?
      unless current_user.has_privilege?(:can_search_across_companies)
        company_type = invoice_type == CUSTOMER ? 'invoices.shipper_id' : 'invoices.vendor_id'
        if current_user.company_classification_tag_ids.present?
          conditions << " AND #{company_type} in (?)"
          values << current_user.associated_company_ids_by_tags
        elsif current_user.subscribed_customer_ids.blank?
          conditions << " AND invoices.customer_id = ?"
          values << 0
        else
          conditions << " AND #{company_type} in (?)"
          values << current_user.subscribed_customer_ids
        end
      end

      unless current_user.search_across_facilities?
        facility_type = invoice_type == CUSTOMER ? :vendor_facility_id : :customer_facility_id
        fids = current_user.subscribed_facility_ids
        conditions << " AND (#{facility_type} in (?)"
        values << fids
        conditions << " OR contracts.bill_processing_facility_id in (?))"
        values << fids
      end
    end
    cond_array = [] << conditions
    cond_array = cond_array + values
  end

  def self.fetch_or_create_from_transport_order(transport_order, attrs={}, check_basic_condition_only=false, only_create=false)
    opts, _build_attrs = get_find_and_build_attrs_by_transport_order(transport_order, attrs, check_basic_condition_only)
    return nil if opts.blank? || _build_attrs.blank?
    return Invoice.create!(_build_attrs) if only_create || transport_order.contract.try(:billing_cycle_period) == Contract::BILLING_CYCLE_PERIOD_SINGLE || transport_order.shipper.is_generic_customer? || transport_order.is_prepaid_or_to_pay_lr?
    Invoice.where(opts).first.presence || Invoice.create!(_build_attrs)
  end

  def self.get_find_and_build_attrs_by_transport_order(transport_order, attrs={}, check_basic_condition_only=false)
    contract, _addl_find_attrs = transport_order.try(:contract), {}
    return [nil, nil] if transport_order.blank? || contract.blank? || (check_basic_condition_only && attrs[:number].blank?)
    _find_attrs = {vendor_id: attrs[:vendor_id].presence || transport_order.try(:service_provider_id), 
                   customer_id: attrs[:customer_id].presence || transport_order.try(:get_invoice_customer_id),
                   shipper_id: attrs[:shipper_id].presence || transport_order.try(:shipper_id)}
    if transport_order.is_prepaid_or_to_pay_lr?
      invoice_starting_date, invoice_ending_date = transport_order.transaction_date.to_date, transport_order.transaction_date.to_date
      _addl_find_attrs[:company_name] = transport_order.consignor_company_name if transport_order.try(:shipper).try(:is_generic_customer) == true && transport_order.is_prepaid_lr?
      _addl_find_attrs[:company_name] = transport_order.consignee_company_name if transport_order.try(:shipper).try(:is_generic_customer) == true && transport_order.to_pay?
    else
      invoice_starting_date, invoice_ending_date = contract.try(:invoice_duration_dates_per_billing_cycle, attrs[:service_date].presence || Date.current) if attrs[:billing_cycle_code].blank? || attrs[:invoice_date].blank? || attrs[:invoice_due_date].blank?
    end
     contract_billing_period = transport_order.shipper.is_generic_customer? || transport_order.is_prepaid_or_to_pay_lr? ? "single_#{invoice_starting_date}_#{invoice_ending_date}" : "#{contract.billing_cycle_period}_#{invoice_starting_date}_#{invoice_ending_date}"
    _addl_find_attrs[:billing_cycle_code] = attrs[:billing_cycle_code].presence || contract_billing_period
    _addl_find_attrs[:invoice_group] = attrs[:invoice_group].presence || transport_order.try(:invoice_group)
    _addl_find_attrs[:customer_facility_id] = attrs[:customer_facility_id].presence || transport_order.invoice_to_facility_id
    _addl_find_attrs[:vendor_facility_id] = attrs[:vendor_facility_id].presence || transport_order.invoice_from_facility_id
    _addl_find_attrs[:print_group] = attrs[:print_group].presence || contract.try(:invoice_print_group)
    _addl_find_attrs[:invoice_date] = (attrs[:invoice_date].presence || invoice_ending_date).try(:to_time).try(:localtime)
    _addl_find_attrs[:status] = attrs[:status].presence || IN_PROGRESS
    _addl_find_attrs[:maker] = attrs[:maker].presence || MAKER_AUTO
    _addl_find_attrs[:is_generic_customer_invoice] = transport_order.try(:shipper).is_generic_customer?
    invoice_to_facility = Facility.where(id: transport_order.invoice_to_facility_id).last
    invoice_from_facility = Facility.where(id: transport_order.invoice_from_facility_id).last
    _addl_find_attrs[:customer_gst_number] = transport_order.try(:shipper).is_generic_customer? ? transport_order.transport_order_extension.try(:gst_number) : invoice_to_facility.try(:gst_no)
    _addl_find_attrs[:vendor_gst_number] = invoice_from_facility.try(:gst_no).presence
    if (attrs[:customer_id].presence || transport_order.try(:get_invoice_customer_id)) == Company.consumer_company&.id && (transport_order.is_prepaid_or_to_pay_lr?)
      s= transport_order.is_prepaid_lr? ? "consignor" : "consignee"
      _addl_find_attrs[:invoice_addressline_1] = transport_order.try("#{s}_address_line1".to_sym)
      _addl_find_attrs[:invoice_addressline_2] = transport_order.try("#{s}_address_line2".to_sym)
      _addl_find_attrs[:invoice_addressline_3] = transport_order.try("#{s}_address_line3".to_sym)
      _addl_find_attrs[:invoice_pincode] = transport_order.try("#{s}_pin".to_sym)
      _addl_find_attrs[:invoice_state] = transport_order.try("#{s}_state".to_sym)
      _addl_find_attrs[:invoice_city] = transport_order.try("#{s}_city".to_sym)
    elsif transport_order.try(:shipper).is_generic_customer? && transport_order.is_prepaid_or_to_pay_lr?
      s = transport_order.is_prepaid_lr? ? "consignor" : "consignee"
      _addl_find_attrs[:invoice_addressline_1] = transport_order.try("#{s}_address_line1".to_sym)
      _addl_find_attrs[:invoice_addressline_2] = transport_order.try("#{s}_address_line2".to_sym)
      _addl_find_attrs[:invoice_addressline_3] = transport_order.try("#{s}_address_line3".to_sym)
      _addl_find_attrs[:invoice_pincode] = transport_order.try("#{s}_pin".to_sym)
      _addl_find_attrs[:invoice_state] = transport_order.try("#{s}_state".to_sym)
      _addl_find_attrs[:invoice_city] = transport_order.try("#{s}_city".to_sym)
    end
    _find_attrs[:number] = attrs[:number] if attrs[:number].present?
    _find_attrs = _find_attrs.merge(_addl_find_attrs) unless check_basic_condition_only

    _build_attrs = _find_attrs.merge(_addl_find_attrs)
    _build_attrs[:provided_service_option_id] = attrs[:provided_service_option_id].presence || transport_order.try(:provided_service_option_id)
    _build_attrs[:due_date] = attrs[:due_date].presence || (transport_order.is_prepaid_or_to_pay_lr? ? invoice_ending_date  : transport_order.try(:invoice_due_date_for, invoice_ending_date) )
    _build_attrs[:payment_terms] = attrs[:payment_terms].presence || contract.try(:payment_terms).presence || invoice_to_facility.try(:payment_terms).presence || invoice_from_facility.try(:payment_terms).presence
    _build_attrs[:skip_recompute_tax] = attrs[:skip_recompute_tax] if attrs[:skip_recompute_tax].present?

    [:customer_gst_number, :vendor_gst_number].each do |attr|
      next unless _find_attrs.keys.include?(attr)
      _find_attrs[attr] = [nil, ""] if _find_attrs[attr].blank?
    end

    return _find_attrs, _build_attrs
  end

  def add_consignment(consignment)
=begin
### Why should we recompute tax here?  if we need to, let us use recompute_tax!
    tax_line = consignment.charge_line_items.select(&:service_tax?).first
    if tax_line.present?
      tax = consignment.computed_tax
      consignment.total_charge +=  (tax - tax_line.total_charge.to_f)
      tax_line.update_attributes!("total_charge" => tax, "unit_charge" => tax)
    end
=end
    consignment.update_attributes!(invoice_id: id)
    consignment.create_or_update_transport_order_extension!(invoice_eligible_date: invoice_date) unless consignment.try(:transport_order_extension).try(:invoice_eligible_date).present?
    consignment.delete_and_recompute_tax_charges
    #self.update_attribute(:total_charge, self.total_charge + consignment.total_charge.to_f) -- total charge field is not used
    _h = {}
    _h[:transport_order_contract_id] = consignment&.contract_id if transport_order_contract_id.blank? && consignment&.contract_id.present?
    _h[:invoice_group] = consignment&.invoice_group if invoice_group.blank? && consignment&.invoice_group.present?
    _h[:provided_service_option_id] = consignment&.provided_service_option_id if provided_service_option_id.blank? && consignment&.provided_service_option_id.present?
    _h.present? ? self.update_attributes(_h) : true
  end

  def remove_consignment(consignment)
    #self.update_attribute(:total_charge, self.total_charge - consignment.total_charge.to_f) -- total charge is not used
    consignment.update_attributes!(invoice_id: nil)
    self.reload
    if !self.transport_orders.exists?
      self.update_attributes(transport_order_contract_id: nil, provided_service_option_id: nil, invoice_group: nil)
    else
      transport_order = self.transport_orders.first
      _h = {}
      _h[:transport_order_contract_id] = transport_order&.contract_id if transport_order_contract_id != transport_order&.contract_id
      _h[:invoice_group] = transport_order&.invoice_group if invoice_group != transport_order&.invoice_group
      _h[:provided_service_option_id] = transport_order&.provided_service_option_id if provided_service_option_id != transport_order&.provided_service_option_id
      self.update_attributes(_h) if _h.present?
    end
    # We don't want to change invoice_eligible_date once stamped
    #consignment.create_or_update_transport_order_extension(invoice_eligible_date: nil)
  end

  def find_eligible_challans_and_add_to_invoice(number)
     _transport_order = find_eligible_challans_or_lrs(number)
     @transport_order  = _transport_order&.select(&:contract_id).select { |lr| lr.automatic_charge_computation_required? && lr.edit_charge? } if _transport_order.present?
     @transport_order = @transport_order.first if @transport_order.present? && @transport_order.size == 1
     raise APIError.new(message: "Entered LR/Challan/Trip is not rated", status: APIError::RecordInvalid) if _transport_order.present? && !@transport_order.present?
     raise APIError.new(message: "LR is Prepaid or To Pay", status: APIError::RecordInvalid) if @transport_order.is_a?(Lr) && @transport_order.is_prepaid_or_to_pay_lr?
     _so_list = find_eligible_sos(number)
     @so_list  = _so_list&.select(&:contract_id).select { |lr| lr.automatic_charge_computation_required? && lr.edit_charge? } if _so_list.present?
      raise APIError.new(message: "SO #{number} is not rated", status: APIError::RecordInvalid) if _so_list.present? && !@so_list.present? 
      raise APIError.new(message: "challan/transportorder #{number} does not match with invoice", status: APIError::RecordInvalid) unless @transport_order.present? || @so_list.present?
      add_consignment(@transport_order) if @transport_order.present?
      if @so_list.present?
        @so_list.each do |tr|
          add_consignment(tr) if tr.present?
        end
      end
  end

  def find_eligible_challans_or_lrs(number)
    _transport_orders = TransportOrder.where(number: number).uncanceled
    _transport_orders = _transport_orders.map { |tr| [tr, tr.outsourced_from_lr, find_last_mile_child_lr(tr)]}.flatten.uniq.compact
    _transport_orders = _transport_orders.reject(&:canceled?).select{|tr| tr.service_provider_id == self.vendor_id && tr.shipper_id == self.shipper_id}

    if _transport_orders.blank?
      _manifests = Manifest.where(number: number).where(service_provider_id: [shipper_id, vendor_id]).all
      _transport_orders = _manifests.select{|m| m.service_provider_id == self.vendor_id}.map(&:trip_order).compact.uniq
      _transport_orders += _manifests.select{|m| m.service_provider_id == self.shipper_id}.map(&:challan).compact.uniq
      _transport_orders = _transport_orders.reject(&:canceled?).select{|tr| tr.service_provider_id == self.vendor_id && tr.shipper_id == self.shipper_id}
    end
    _transport_orders if _transport_orders.present?
  end

  def find_last_mile_child_lr(lr)
    lr.try(:last_mile_child_lr) if lr.respond_to?(:last_mile_child_lr,true)
  end
  
  #new method to add sos to invoice
  def find_eligible_sos(number)
    if number.upcase.start_with?("SSO")
      _transport_orders = SupplementaryServiceOrder.customer_bills_by_number(number, shipper_id).presence
      _transport_orders ||= SupplementaryServiceOrder.vendor_bills_by_number(number, vendor_id).presence
      _transport_orders ||= []
    else
      _consignments = TransportOrder.where(number: number).uncanceled
      _consignments = _consignments.map { |tr| [tr, tr.outsourced_from_lr]}.flatten.uniq.compact
      #first trying for customer supp service order bills
      _service_orders   = _consignments.map{|to| to.supplementary_service_orders.select{|so| so.customer_id == self.shipper_id && so.status!= "Canceled"} }.flatten.uniq.compact
      _transport_orders = _service_orders.map{|so| so.customer_supplementary_service_order_bill}.flatten.uniq.compact
      #then trying for vendor supp service order bills
      if _transport_orders.blank?
        _service_orders   = _consignments.map{|to| to.supplementary_service_orders.select{|so| so.service_provider_id == self.vendor_id && so.status!= "Canceled"} }.flatten.uniq.compact
        _transport_orders = _service_orders.map{|so| so.vendor_supplementary_service_order_bill}.flatten.uniq.compact
      end
    end
    _transport_orders = _transport_orders&.reject{|tr| tr.invoice_id == self.id}
    _transport_orders = _transport_orders&.reject(&:canceled?).select{|tr| tr.service_provider_id == self.vendor_id && tr.shipper_id == self.shipper_id}
    _transport_orders if _transport_orders.size >= 1
  end

  def similar_open_invoices
    _invoice_group = invoice_group.present? ? invoice_group.strip : ["", nil]
    Invoice.where(vendor_id: vendor_id, customer_id: customer_id, shipper_id: shipper_id, invoice_group: _invoice_group, status: Invoice::IN_PROGRESS).where("id != ?", id)
  end

  def contract
    @contract ||= self.transport_order_contract.presence || transport_order_contracts.first
  end

  def contract_service
    contract.try(:service)
  end

  def invoice_service
    @invoice_service ||= overridden_service.presence || contract_service.presence || provided_service&.service
  end

  def vendor_address
    @vendor_address ||= vendor_facility.presence || contract.try(:invoice_from).presence || vendor.try(:primary_facility)
  end

  def vendor_address_full
    vendor_address.address
  end

  def customer_address
    @customer_address ||= customer_facility.presence || contract.try(:invoice_to).presence || customer.try(:primary_facility)
  end
  
  def warning_indicator
    title=[]
    title.push('Revision Pending') if revision_pending?
    title.push('To Facility is in Hold') if customer_address&.is_commercial_hold?
    title.push('From Facility is in Hold') if vendor_address&.is_commercial_hold?
    title.join(' ,')
  end

  def customer_address_full
    customer_address.address
  end

  def print_template
    'invoice_print'
  end

  def email_template
    'invoice_email'
  end

  def self.bulk_invoice_email_template
    'bulk_invoice_email'
  end

  def actual_template_name(current_company)
    if current_company.id == shipper_id
      companies = [vendor_id,shipper_id].compact.uniq
    else
      companies = [shipper_id,vendor_id].compact.uniq
    end
    base_name = TemplateHelper.template(SHIPX_PRINT, print_template,companies, print_group, invoice_date)
    base_name.split('/').last
  end

  def get_print_address(override_address, address_from_invoice, address_from_contract)
    return address_from_contract unless override_address
    current_address = address_from_invoice.is_a?(Array) ? address_from_invoice.map(&:presence).compact.join(", ") : address_from_invoice
    #current_address.present? ? current_address : address_from_contract
  end

  def overridden_address_fields
    [invoice_addressline_1, invoice_addressline_2, invoice_addressline_3, invoice_city, invoice_state, invoice_pincode].select(&:present?)
  end

  def overridden_address?
    overridden_address_fields.present?
  end

  def e_invoice_qrcode_base_name
    "EINVOICE_QRCode_#{id}_#{number}"
  end

  def generate_e_invoice_qrcode
    TranstechHelper.generate_qrcode_from_base64(e_invoice_qrcode_base_name, e_invoice_code)
  end

  def e_invoice_qrcode_url
    TranstechHelper.barcode_url(e_invoice_qrcode_base_name)
  end

  def invoice_header_level_method_xml
    [ :id, :vendor_code, :vendor_name, :customer_code, :customer_name, :shipper_code, :shipper_name, :customer_facility_name, :vendor_facility_name, :total_charge, :total_charge_in_words, :other_charge, :total_advance_paid,
      :total_balance_payable, :total_charge_without_tax_in_words, :total_tax_in_words, :total_tds_paid, :country_currency_code]
  end

  def invoice_header_level_xml(xml, rec, is_vendor=false, is_customer=false)
    xml.tag!('show-advance-paid', rec.show_advance_paid?)
    xml.tag!('due-date', TranstechHelper.notify_date_without_time(rec.due_date))
    xml.tag!('due-date-time', TranstechHelper.notify_date(rec.due_date))
    xml.tag!('invoice-date', TranstechHelper.notify_date_without_time(rec.invoice_date))
    xml.tag!('invoice-date-fin-year', "#{rec.try(:invoice_date).year}-#{rec.try(:invoice_date).year + 1}")
    xml.tag!('invoice-date-time', TranstechHelper.notify_date(rec.invoice_date))
    xml.tag!('billing-dates-from',rec.try(:billing_dates).try(:join, ',').try(:partition, ',').try(:first).try(:to_time).try(:strftime, "%d-%b-%Y"))
    xml.tag!('billing-dates-to',rec.try(:billing_dates).try(:join, ',').try(:partition, ',').try(:last).try(:to_time).try(:strftime, "%d-%b-%Y"))
    xml.tag!('number', rec.display_invoice_number)
    xml.tag!('customer_ref_number', rec.try(:customer_ref_number))
    xml.tag!('shipx-invoice-id', rec.id)
    xml.tag!('status',rec.status)
    xml.tag!('invoice-service-code', rec.invoice_service_code)
    xml.tag!('hsn-sac-number', rec.hsn_code) #new
    xml.tag!('invoice-submitted-date', TranstechHelper.notify_date_without_time(rec.closed? ? rec.try(:closed_at) : rec.try(:submitted_at)))
    xml.tag!('customer-ref-number', rec&.customer_ref_number)

    xml.tag!('e-invoice-status', rec.e_invoice_status)
    if e_invoice_status == Invoice::SUBMITTED
      xml.tag!('e-invoice-number', rec.e_invoice_number)
      xml.tag!('e-invoice-code', rec.e_invoice_code)
      xml.tag!('e-invoice-qrcode-url', rec.e_invoice_qrcode_url)
    end
    override_address_line = rec.overridden_address?

    xml.tag!('vendor-address-code', rec.vendor_address.try(:code))
    xml.tag!('vendor-address-line1', get_print_address(is_vendor && override_address_line, rec.invoice_addressline_1, rec.vendor_address.try(:address_line1)))
    xml.tag!('vendor-address-line2', get_print_address(is_vendor && override_address_line, rec.invoice_addressline_2, rec.vendor_address.try(:address_line2)))
    xml.tag!('vendor-address-line3', get_print_address(is_vendor && override_address_line, rec.invoice_addressline_3, rec.vendor_address.try(:address_line3)))
    xml.tag!('vendor-city-name', get_print_address(is_vendor && override_address_line, [rec.invoice_city, rec.invoice_state], rec.vendor_address.try(:city_name)))
    xml.tag!('vendor-pin', get_print_address(is_vendor && override_address_line, rec.invoice_pincode, rec.vendor_address.try(:pin)))

    xml.tag!('vendor-state', get_print_address(is_vendor && override_address_line, rec.invoice_state, rec.vendor_address.try(:state)))
    xml.tag!('vendor-state-code', get_print_address(is_vendor && override_address_line, State.code_for(rec.invoice_state), rec.vendor_address.try(:state_code)))
    xml.tag!('vendor-user-name', rec.vendor_address.try(:primary_user).try(:name))
    xml.tag!('vendor-phone-number', rec.vendor_address.try(:phone_number))
    xml.tag!('vendor-user-email', rec.vendor_address.try(:primary_user).try(:email))

    xml.tag!('customer-address-code', rec.customer_address.try(:code))
    xml.tag!('customer-address-line1', get_print_address(is_customer && override_address_line, rec.invoice_addressline_1, rec.customer_address.try(:address_line1)))
    xml.tag!('customer-address-line2', get_print_address(is_customer && override_address_line, rec.invoice_addressline_2, rec.customer_address.try(:address_line2)))
    xml.tag!('customer-address-line3', get_print_address(is_customer && override_address_line, rec.invoice_addressline_3, rec.customer_address.try(:address_line3)))
    xml.tag!('customer-city-name', get_print_address(is_customer && override_address_line, [rec.invoice_city, rec.invoice_state], rec.customer_address.try(:city_name)))
    xml.tag!('customer-pin', get_print_address(is_customer && override_address_line, rec.invoice_pincode, rec.customer_address.try(:pin)))
    xml.tag!('customer-state', get_print_address(is_customer && override_address_line, rec.invoice_state, rec.customer_address.try(:state)))
    xml.tag!('customer-state-code', get_print_address(is_customer && override_address_line, State.code_for(rec.invoice_state), rec.customer_address.try(:state_code)))
    xml.tag!('customer-user-name', rec.customer_address.try(:primary_user).try(:name))
    xml.tag!('customer-phone-number', rec.customer_address.try(:phone_number))
    xml.tag!('customer-user-email', rec.customer_address.try(:primary_user).try(:email))
    xml.tag!('additional-notes-1', rec.additional_notes_1)
    xml.tag!('additional-notes-2', rec.additional_notes_2)
    xml.tag!('additional-notes-3', rec.additional_notes_3)
    xml.tag!('closing-notes', rec.closing_notes)

    xml.tag!('cst-number', rec.vendor.try(:cst_number))
    xml.tag!('st-number', rec.vendor.try(:st_number))
    xml.tag!('tin', rec.vendor_facility.try(:tin) || rec.vendor_address.try(:tin))
    xml.tag!('logo',rec.vendor.try(:logo))
    xml.tag!('logo-small',rec.vendor.try(:logo, :small))
    xml.tag!('vendor-gst-number',rec.vendor_address.try(:gst_no))
    xml.tag!('vendor-pan-no', rec.vendor.try(:pan_number))
    xml.tag!('vendor-address-text',rec.vendor_address.try(:address))

    xml.tag!('customer-cst-number', rec.customer.try(:cst_number))
    xml.tag!('customer-st-number', rec.customer.try(:st_number))
    xml.tag!('customer-tin', rec.customer_facility.try(:tin) || rec.customer_address.try(:tin))
    xml.tag!('customer-gst-number', rec.customer_gst_number)
    xml.tag!('customer-pan-number', rec.customer.try(:pan_number))

    xml.tag!('service-provider-address-text',ServiceProvider.find(rec.vendor_id).try(:address_text))

    xml.tag!('transport-orders-count',rec.transport_orders.count)
    xml.tag!("proforma-invoice", rec.prepared? ? 'PROFORMA ': '')
    xml.tag!('generic-customer-name', rec.company_name)
    xml.tag!('billing-cycle', rec.billing_cycle_code&.humanize) if rec.billing_cycle_code.present?

    xml.tag!('vendor-ro-primary-name', rec.vendor_facility&.regional_office&.primary_user&.name)
    xml.tag!('vendor-ro-primary-mobile', rec.vendor_facility&.regional_office&.primary_user&.mobile_number)
    xml.tag!('vendor-ro-primary-email', rec.vendor_facility&.regional_office&.primary_user&.email)

    xml.tag!('vendor-bank-name', vendor_payment_account&.account_provider_name)
    xml.tag!('vendor-bank-account-no', vendor_payment_account&.account_number)
    xml.tag!('vendor-bank-ifsc', vendor_payment_account&.account_provider_identifier)

    xml.tag!('bill-processing-receipt-bank-name', bill_processing_facility_receipt_account&.account_provider_name)
    xml.tag!('bill-processing-receipt-bank-account-no', bill_processing_facility_receipt_account&.account_number)
    xml.tag!('bill-processing-receipt-bank-ifsc', bill_processing_facility_receipt_account&.account_provider_identifier)

    xml.tag!('bill-processing-facility-primary-name', rec.contract&.bill_processing_facility&.primary_user_name)
    xml.tag!('bill-processing-facility-primary-email', rec.contract&.bill_processing_facility&.primary_user&.email)
    xml.tag!('bill-processing-facility-primary-mobile', rec.contract&.bill_processing_facility&.primary_user&.mobile_number)
    xml.tag!('bill-processing-facility-name', rec.contract&.bill_processing_facility&.name)
    xml.tag!('bill-processing-facility-code', rec.contract&.bill_processing_facility&.code)

    if rec.credit_note?
      xml.tag!('is-credit-note', true)
      xml.tag!('is-debit-note', false)
    elsif rec.debit_note?
      xml.tag!('is-debit-note', true)
      xml.tag!('is-credit-note', false)
    else
      xml.tag!('is-credit-note', false)
      xml.tag!('is-debit-note', false)
    end

    if rec.contract.present?
      xml.tag!('contract-name', contract.try(:name))
      xml.tag!('credit-days',contract.try(:actual_credit_days))
      xml.tag!('contract-service-code', contract_service_code)
      xml.tag!('contract-service-description', contract_service.try(:description))
      xml.tag!('cgst-percentage', rec.cgst_percentage)
      xml.tag!('sgst-percentage', rec.sgst_percentage)
      xml.tag!('igst-percentage', rec.igst_percentage)
      xml.tag!('utgst-percentage',rec.utgst_percentage)
      reverse_charge = Gst.gst_reverse_charge?(contract.try(:provided_service), invoice_date)
      result = reverse_charge ? "Yes" : "No"
      xml.tag!('gst-payable-under-reverse-charge', result)
     # xml.tag!('gst-payable-under-reverse-charge', Gst.gst_reverse_charge?(contract.try(:provided_service), invoice_date))
    end
  end

  def invoice_additional_ref_xml(xml, rec, is_vendor=false, is_customer=false)
    additional_ref_keys = rec.additional_ref_with_config.keys.sort_by(&:downcase)
    (0..additional_ref_keys.size - 1).step(2).map do |a|
      xml.tag!(additional_ref_keys[a].to_s.parameterize('-'), rec.additional_ref_with_config[additional_ref_keys[a]]["value"].presence || "")
      xml.tag!(additional_ref_keys[a+1].to_s.parameterize('-'), rec.additional_ref_with_config[additional_ref_keys[a+1]]["value"].presence || "") if a < additional_ref_keys.size-1
    end
  end

  def transport_order_level_method_xml(inner_level=nil)
    to_methods = [:number, :transport_order_reference, :weight_in_tonnes, :volumetric_weight_in_kgs, :consignor_city, :consignor_pin,
                  :consignor_state, :consignee_city, :consignee_pin, :consignee_state, :consignor_company_name, :consignee_company_name, :weight_in_kgs, 
                  :volumetric_weight_in_tonnes, :ref1, :ref2, :product_name, :driver_name, :driver_mobile_number, :consignor_facility_code,
                  :consignee_facility_code,:eway_bill, :consignment_value, :chargable_weight_in_kgs, :chargable_weight_in_tonnes, :serving_facility_at_origin_name, :serving_facility_at_destination_name,:consignment_type]
    inner_level.present? ? to_methods : to_methods += [:summary_with_delivery, :charges_cess1_rate, :charges_cess2_rate, :freight_charge, :display_payments]
  end

  def transport_order_level_xml(xml, rec, inner_level=nil)
    xml.tag!("lr-trip-number", rec.respond_to?(:manifests) ? rec.manifests&.first&.number : nil) # new for iutn #new_pfizer
    xml.tag!("lr-vehicle-number", rec.respond_to?(:manifests) ? rec.manifests&.first&.vehicle_number : nil) # new for iutn #new_pfizer
    xml.tag!("lr-moment-type", rec&.consignor_address&.facility_category&.name) #new_pfizer
    xml.tag!("lr-location-type", rec&.notes) #new_pfizer
    xml.tag!("type", rec.type)
    xml.tag!("is-ftl", rec.is_full_load?)
    xml.tag!("id", rec.id)
    xml.tag!("challan-consignee-city", rec.respond_to?(:challan_consignee_city) ? rec.try(:challan_consignee_city) : rec.consignee_city)
    xml.tag!("product-invoice-number", rec.invoice_number)
    xml.tag!("lr-product-invoice-number", rec&.invoice_number)
    xml.tag!("postion", @xml_loop_increment = @xml_loop_increment.to_i + 1)
    xml.tag!("created-at", TranstechHelper.notify_date_without_time(rec.created_at))
    xml.tag!("created-at-time", TranstechHelper.notify_date(rec.created_at))
    xml.tag!("ready-for-pickup-at", TranstechHelper.notify_date_without_time(rec.ready_for_pickup_at))
    xml.tag!("ready-for-pickup-at-time", TranstechHelper.notify_date(rec.ready_for_pickup_at))
    xml.tag!("delivered-at", TranstechHelper.notify_date_without_time(rec.delivered_at))
    xml.tag!("delivered-at-time", TranstechHelper.notify_date(rec.delivered_at))
    xml.tag!("service-option", rec.try(:provided_service_option).try(:name))
    xml.tag!("eway-bill",rec.try(:eway_bill)) if rec.is_a?(Lr)
    xml.tag!("no-of-trucks",rec.try(:number_of_trucks_required)) if rec.is_a?(Lr)
    xml.tag!("pickup-distance",rec.try(:pickup_distance))
    xml.tag!("delivery-distance",rec.try(:delivery_distance))
    xml.tag!('charge-line-unit-rate',rec.charge_line_unit_rate)
    xml.tag!('charge-line-unit-measure',rec.charge_line_unit_measure)
    xml.tag!('charge-line-actual-units',rec.charge_line_actual_units)
    xml.tag!('charge-line-estimated-units',rec.charge_line_estimated_units)
    xml.tag!("pod-attachment", rec.try(:pod_attachment).try(:document))
    xml.tag!("pod-file-name", rec.try(:pod_attachment).try(:document_file_name))
    xml.tag!("lr-inventory-reference",rec.contents.map(&:inventory_reference).join(', ')) if rec.is_a?(Lr)
    xml.tag!("date-of-delivery", TranstechHelper.notify_date_without_time(Lr.where(id:rec&.contents&.first&.lr_id)&.first&.delivered_at)) if rec.is_a?(Lr)#new
    xml.tag!("lr-product-category-name", rec.respond_to?(:lr_contents) ? rec.lr_contents&.first&.product_category_name : nil) if rec.is_a?(Lr)#new
    xml.tag!("delivery-order-number", rec.respond_to?(:lr_contents) ? rec.lr_contents&.first&.delivery_order_number : nil) if rec.is_a?(Lr)#new

    if inner_level.blank?
      xml.tag!("other-charge", TranstechHelper.notify_price(rec.other_charge))
      xml.tag!("service-tax", TranstechHelper.notify_price(rec.service_tax))
      xml.tag!("tax-rate", rec.tax_rate('freight_charge'))
      xml.tag!("total-advance-paid", TranstechHelper.notify_price(rec.total_advance_paid))
      xml.tag!("total-balance-payable", TranstechHelper.notify_price(rec.total_balance_payable))
      xml.tag!("total-charge", TranstechHelper.notify_price(rec.total_charge))
    end

    if rec.try(:rating_rule).present?
      rating_rule = rec.rating_rule
      xml.tag!('rating-rule-freight-charge',rating_rule.forward_transportation_charges_per_unit)
      xml.tag!('rating-rule-min-charge',rating_rule.min_charges)
      xml.tag!('rating-rule-fixed-charge',rating_rule.fixed_charges)
      xml.tag!('rating-rule-minimum-units',rating_rule.minimum_units.to_f)
      xml.tag!('rating-rule-minimum-units-measure',rating_rule.unit) if rating_rule.minimum_units.to_f > 0
      xml.tag!('rating-rule-unit',rating_rule.unit)
      xml.tag!('rating-rule-lower-unit-limit',rating_rule.lower_unit_limit)
      xml.tag!('rating-rule-higher-unit-limit',rating_rule.higher_unit_limit)
    end

    if rec.type == "TripOrder" && rec.manifest.present?
      manifest = rec.manifest
      lane = manifest.lane
      challan = manifest.challan
      xml.tag!("vehicle-number", manifest.vehicle_number)
      xml.tag!("truck-type", manifest.truck_category.try(:name))
      xml.tag!("truck-weight", manifest.truck_category.try(:max_weight))
      xml.tag!("reference-number", manifest.try(:reference_number))
      xml.tag!("trip-number", manifest.number)
      xml.tag!("lane-name", lane.name)
      xml.tag!("origin-name", lane.origin_name)
      xml.tag!("destination-name", lane.destination_name)
      xml.tag!("dispatch-date", TranstechHelper.notify_date_without_time(manifest.dispatch_time))
      xml.tag!("dispatch-date-time", TranstechHelper.notify_date(manifest.dispatch_time))
      xml.tag!("odometer-start", challan.odometer_start.to_f)
      xml.tag!("odometer-end", challan.odometer_end.to_f)
      xml.tag!("distance", challan.respond_to?(:distance_ran) && challan.distance_ran.to_f > 0   ? challan.distance_ran.to_f.round(2) : challan.distance.to_f.round(2))
      xml.tag!("number-of-packages", manifest.number_of_packages)
    else
      if rec.type == "AttachedVehicleOrder"
        xml.tag!("vehicle-number", rec.attached_vehicle.try(:vehicle).try(:registration_number))
        xml.tag!("truck-type", rec.attached_vehicle.try(:truck_category_name))
        xml.tag!("truck-weight", rec.attached_vehicle.try(:vehicle).try(:truck_category).try(:max_weight))
        xml.tag!("leased-service-provider-name", rec.attached_vehicle.try(:leased_service_provider).try(:name))
        xml.tag!("free-kms", rec.free_and_used_kms[0].to_f.round(2))
        xml.tag!("used-kms", rec.free_and_used_kms[1].to_f.round(2))
      elsif rec.is_full_load?
        xml.tag!("vehicle-number", rec.vehicle.try(:registration_number))
        xml.tag!("truck-type", rec.truck_category.try(:name))
        xml.tag!("truck-weight", rec.truck_category.try(:max_weight))
        if rec.is_a?(Challan) && rec.requestable.is_a?(Manifest)
          xml.tag!("trip-number", rec.requestable.number)
          xml.tag!("is-pickup-trip", rec.requestable.pickup?)
          xml.tag!("is-linehaul-trip", rec.requestable.non_feeder_line_haul?)
          xml.tag!("is-delivery-trip", rec.requestable.delivery?)
          xml.tag!("is-feeder-trip", rec.requestable.feeder?)
        end
        xml.tag!("odometer-start", rec.odometer_start.to_f)
        xml.tag!("odometer-end", rec.odometer_end.to_f)
        xml.tag!("distance", rec.respond_to?(:distance_ran) && rec.distance_ran.to_f > 0  ? rec.distance_ran.to_f.round(2) : rec.distance.to_f.round(2))
        xml.tag!("number-of-packages", rec.try(:number_of_packages))
      elsif rec.type == "SuppServiceOrderBill"
        xml.tag!('so-service-item', rec.supplementary_service_order.supplementary_service_order_lines.map(&:service_item).map(&:display_name).compact.join(','))
        xml.tag!('so-units', rec.supplementary_service_order.supplementary_service_order_lines.map(&:units).map(&:to_f).reduce('+').to_f)
	xml.tag!('so-units-completed', rec.supplementary_service_order.supplementary_service_order_lines.map(&:units_completed).map(&:to_f)&.reduce('+').to_f)
        xml.tag!('so-unit-type', rec.supplementary_service_order.supplementary_service_order_lines.map(&:unit_type).join(','))
        xml.tag!('so-created-at', TranstechHelper.notify_date_without_time(rec.supplementary_service_order.created_at))
	xml.tag!('so-facility-state', rec.supplementary_service_order.facility&.state)
        xml.tag!('so-facility-address', rec.supplementary_service_order.facility&.address)
        xml.tag!('so-facility-gst', rec.supplementary_service_order.facility&.gst_no)
      elsif rec.type != "SuppServiceOrderBill"
        pro_challan_last = rec.procurement_challans.last
        xml.tag!("vehicle-number", pro_challan_last.try(:vehicle).try(:registration_number))
        xml.tag!("truck-type", pro_challan_last.try(:truck_category).try(:name))
        xml.tag!("truck-weight", pro_challan_last.try(:truck_category).try(:max_weight))
        xml.tag!("odometer-start", pro_challan_last.try(:odometer_start).to_f)
        xml.tag!("odometer-end", pro_challan_last.try(:odometer_end).to_f)
        xml.tag!("distance", pro_challan_last.respond_to?(:distance_ran) && pro_challan_last.distance_ran.to_f > 0  ? pro_challan_last.distance_ran.to_f.round(2) : pro_challan_last.try(:distance).to_f.round(2))
        xml.tag!("number-of-packages", rec.try(:number_of_packages))
      end
      xml.tag!("dispatch-date", TranstechHelper.notify_date_without_time(rec.dispatch_date))
      xml.tag!("dispatch-date-time", TranstechHelper.notify_date(rec.dispatch_date))
      xml.tag!("origin-lat", rec.origin_geo_vector.try(:lat).to_f)
      xml.tag!("origin-lng", rec.origin_geo_vector.try(:lng).to_f)
      xml.tag!("destination-lat", rec.destination_geo_vector.try(:lat).to_f)
      xml.tag!("destination-lng", rec.destination_geo_vector.try(:lng).to_f)
    end
  end

  def self.bulk_invoice_print_xml(is_vendor=false, is_customer=false, send_pod_zip_link=false, invoices)
   
    _proc = Proc.new do |op, rec|
      if send_pod_zip_link 
        op[:builder].tag!('number', rec.number.presence || rec.shipx_reference)
        op[:builder].tag!('pod-url', rec.pod_zip_attachment_url) 
        op[:builder].tag!('send-pod-url', true)
      end
    end
    if send_pod_zip_link
      invoices.to_xml(skip_instruct: true, only: {}, methods: [], procs: [_proc],  root: 'invoices')
    else
      [].to_xml(root: 'invoices')
    end
  end

  def charges_hash_for_print
    Hash.new.tap do |h|
      charges.map do |k, v|
        h[k.to_s.gsub(/[,\/]/, '-')] = v
      end
    end
  end

  def invoice_print_xml(is_vendor=false, is_customer=false, send_pod_zip_link=false, request_url="")
    _additional_ref = Proc.new do |op, rec|
      invoice_additional_ref_xml(op[:builder], rec, is_vendor, is_customer)
      to_xml(skip_instruct: true, only: {})
    end

    _attachment_proc = Proc.new do |op, rec|
       op[:builder].tag!('document_url', request_url.present? ? URI.join(request_url, rec.document_url).to_s : rec.document_url )
    end

    payment_methods =  [:payment_type, :payment_mode]
    payments_proc = Proc.new do |op, rec|
      op[:builder].tag!('amount', TranstechHelper.notify_price(rec.amount))
      op[:builder].tag!('payment-date', TranstechHelper.notify_date_without_time(rec.payment_date))
      op[:builder].tag!('payment-ref-no', rec.shipx_payment_reference.presence || rec.id)
    end

    _proc = Proc.new do |op, rec|
      invoice_header_level_xml(op[:builder], rec, is_vendor, is_customer)
      op[:builder].tag!('total-invoice-amount', rec.total_invoice_amount)
      op[:builder].tag!('total-tax-amount', rec.service_tax)
      if send_pod_zip_link
        op[:builder].tag!('pod-url', pod_zip_attachment_url)
        op[:builder].tag!('send-pod-url', true)
      end
      payments.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: payment_methods, procs:[payments_proc])
      rec.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_additional_ref], root: 'additional_ref')
      attachments.to_xml(builder: op[:builder], only:{}, methods: [:document_content_type, :document_type], procs: _attachment_proc, skip_instruct:true, root: :attachments)
      charges_hash_for_print.to_xml(builder: op[:builder], skip_instruct: true, only: {}, root: 'charges')
    end

    _triporder_lrs = Proc.new do |op, rec|
      transport_order_level_xml(op[:builder], rec, true)
      to_xml(skip_instruct: true, only: {})
    end

    _avorder_lrs = Proc.new do |op, rec|
      transport_order_level_xml(op[:builder], rec, true)
      to_xml(skip_instruct: true, only: {})
    end

    _to_charge_notes = Proc.new do |op, rec|
			rec.charge_notes.each do |k,v|
				op[:builder].tag!(k.gsub(/[ ,_]/, '-'), v) if v.present?
			end
      to_xml(skip_instruct: true, only: {})
    end

    _to_charges = Proc.new do |op, rec|
			rec.charges.each do |k, v|
        cli = rec.charge_line_items.detect{ |cl| cl.description == k }
        op[:builder].tag!(k.gsub(/[ ,_\/]/, '-'), {unit_measure: cli&.unit_measure, unit_charge: cli&.unit_charge.to_f.round(2)}, v)
			end
      rec.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_to_charge_notes], root: 'notes') if !rec.is_a?(AttachedVehicleOrder)
    end

    @xml_loop_increment = 1

    _document_props = Hash.new.tap do |props|
      props[:only] = {}
      props[:methods] = transport_order_level_method_xml
      props[:procs] = Proc.new do |op, rec|
        transport_order_level_xml(op[:builder], rec)
        rec.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_to_charges], root: 'charges') if rec.get_charge_line_items.present?
        if rec.type == "TripOrder" && rec.lrs.present?
          rec.lrs.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: transport_order_level_method_xml(true), procs:[_triporder_lrs])
        elsif rec.type == "AttachedVehicleOrder" && rec.filtered_transport_orders.present?
          rec.filtered_transport_orders.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: transport_order_level_method_xml(true), procs:[_avorder_lrs])
        end
      end
    end

    _childern = { transport_orders: _document_props }
    to_xml(skip_instruct: true, only: {}, methods: invoice_header_level_method_xml, procs: [_proc], include: _childern, root: 'invoice')
  end

  def self.vendor_bulk_invoices_print_xml(send_pod_zip_link=false, invoices)
    print_xml = ExtensionManager.call_extension(:fetch_custom_print_xml, invoices&.first&.participants, role: "vendor", invoice: invoices, send_pod_zip_link: send_pod_zip_link).try(:first)
    print_xml = self.bulk_invoice_print_xml(true, false, send_pod_zip_link, invoices) if print_xml.blank?
    print_xml
  end

  def self.customer_bulk_invoices_print_xml(send_pod_zip_link=false, invoices)
    print_xml = ExtensionManager.call_extension(:fetch_custom_print_xml, invoices&.first&.participants, role: "customer", invoice: invoices, send_pod_zip_link: send_pod_zip_link).try(:first)
    print_xml = self.bulk_invoice_print_xml(false, true, send_pod_zip_link, invoices) if print_xml.blank?
    print_xml
  end

  def vendor_print_xml(send_pod_zip_link=false)
    print_xml = ExtensionManager.call_extension(:fetch_custom_print_xml, participants, role: "vendor", invoice: self, send_pod_zip_link: send_pod_zip_link).try(:first)
    print_xml = invoice_print_xml(true, false, send_pod_zip_link) if print_xml.blank?
    print_xml
  end

  def customer_print_xml(send_pod_zip_link=false, action_name = nil)
    Rails.logger.info "Action Name: #{action_name}"
    # print_xml = ExtensionManager.call_extension(:fetch_custom_print_xml, participants, role: "customer", invoice: self, send_pod_zip_link: send_pod_zip_link).try(:first)
    print_xml = ExtensionManager.call_extension(:fetch_custom_print_xml, participants, role: "customer", invoice: self, send_pod_zip_link: send_pod_zip_link, action_name: action_name).try(:first)
    print_xml = invoice_print_xml(false, true, send_pod_zip_link) if print_xml.blank?
    print_xml
  end

  def participants
    Array.new.tap do |array|
      array << {:role => :shipper, :company_id => shipper_id}
      array << {:role => :service_provider, :company_id => vendor_id}
    end
  end

  def email_xml(event=nil,is_vendor=false, is_customer=false)
    _proc = Proc.new do |op, rec|
      invoice_header_level_xml(op[:builder], rec, is_vendor, is_customer)
      op[:builder].tag!('occcured-at', TranstechHelper.notify_date(event.try(:occurred_at)))
      op[:builder].tag!('event-description', event.try(:description))
      op[:builder].tag!('event-location', event.try(:event_location_facility).try(:full_name))
    end
    to_xml(skip_instruct: true, only: {},methods: invoice_header_level_method_xml, procs: _proc)
  end

  def sms_xml(event=nil,is_vendor=false, is_customer=false)
    _proc = Proc.new do |op, rec|
      invoice_header_level_xml(op[:builder], rec, is_vendor, is_customer)
      op[:builder].tag!('occcured-at', TranstechHelper.notify_date(event.try(:occurred_at)))
      op[:builder].tag!('event-description', event.try(:description))
      op[:builder].tag!('event-location', event.try(:event_location_facility).try(:full_name))
    end
    to_xml(skip_instruct: true, only: {},methods: invoice_header_level_method_xml, procs: _proc)
  end

  def shipx_message_xml(event=nil,is_vendor=false, is_customer=false)
    _proc = Proc.new do |op, rec|
      invoice_header_level_xml(op[:builder], rec, is_vendor, is_customer)
      op[:builder].tag!('occcured-at', TranstechHelper.notify_date(event.try(:occurred_at)))
      op[:builder].tag!('event-description', event.try(:description))
      op[:builder].tag!('event-location', event.try(:event_location_facility).try(:full_name))
    end
    to_xml(skip_instruct: true, only: {},methods: invoice_header_level_method_xml, procs: _proc)
  end

  def pending_invoice_action?
    transport_orders.detect(&:pending_invoice_action?).present?
  end

  def is_equivalent_invoice?
    is_shipx_generated_invoice == false
  end

  def total_charge_in_words
    CurrencyHelper.number_to_word(total_charge, country_currency_code, currency_subunit)
  end

  def total_charge_without_tax_in_words
    total_charge_without_tax = total_charge.to_f - service_tax.to_f
    CurrencyHelper.number_to_word(total_charge_without_tax, country_currency_code, currency_subunit)
  end

  def total_tax_in_words
    total_tax = service_tax.to_f
    CurrencyHelper.number_to_word(total_tax, country_currency_code, currency_subunit)
  end
  
  def country_currency_code
    shipx_customer.try(:currency_code)
  end

  def currency_subunit
    shipx_customer.try(:currency_subunit)
  end

  def visible_to?(company_id,invoice_type = CUSTOMER)
    #Venky Symmetric with Company.find_invoice ignoring invoice type.
    vendor_id == company_id || customer_id == company_id
  end

  def billing_dates
    if billing_cycle_code.present?
      cycle, start_date_str, end_date_str = billing_cycle_code.split("_")
      start_date = Date.parse(start_date_str) if start_date_str.present?
      end_date = Date.parse(end_date_str) if end_date_str.present?
      [start_date, end_date]
    else
      [nil, nil]
    end
  end

  def first_transport_order_vehicle_number
    return nil if transport_orders.blank?
    transport_order = transport_orders.first
    transport_order.is_a?(TripOrder) ? transport_order.manifest.vehicle_number : transport_order.is_a?(AttachedVehicleOrder) ? transport_order.attached_vehicle.try(:vehicle).try(:registration_number) :
    transport_order.try(:vehicle_number)
  end

  def first_transport_order_driver_name
    return nil if transport_orders.blank?
    transport_orders.first.driver_name
  end

  def display_invoice_number
    number || id
  end

  def additional_notes
    [additional_notes_1, additional_notes_2, additional_notes_3].map(&:presence).compact.join(" / ")
  end

  def payment_enabled?
    self.shipper.is_payment_enabled? || self.customer&.is_payment_enabled?
  end

  def mediator_id
    contract.try(:mediator_id)
  end

  def update_payments(params)
    TransportOrder.transaction do
      payments_attributes = params.delete('payments')
      if payments_attributes['amount'].present?
        payments_attributes['sequence_number'] = payments.size + 100
        _build = payments.build(payments_attributes)
        _build.tds_amount = payments_attributes[:tds_amount] unless payments_attributes[:tds_percentage].present?
        _build.payor_id = customer_id unless _build.payor_id.present?
        _build.payee_id = vendor_id unless _build.payee_id.present?
        _build.errors.full_messages.each{|e| errors.add(:base, e.to_s)}  unless _build.valid?
        return unless _build.valid?
        save!
        credit_back_short_term_credit_ledger_balance!(payments_attributes['amount']) if payments_attributes['status'] == Payment::STATUS_PAID
        raise ActiveRecord::Rollback if errors.present?
        pg_payment_attributes = payments_attributes.delete(:pg_payment) if _build.payment_mode == "PaymentGateway"
        pg_payment_attributes[:payee_name] = customer_name.gsub(/[^a-zA-Z0-9 \.\-\_ ]/, '')[0...55] if pg_payment_attributes.present?

        if _build.payment_mode == "PaymentGateway"
          _build.initiate_pg_payment(PaymentTid.find(pg_payment_attributes[:payment_tid_id]), pg_payment_attributes)
          _build.errors.full_messages.each{|e| errors.add(:base, e.to_s)} if _build.errors.present?
          _build.active = false if _build.errors.present?
          _build.save
          return false if errors.present?
        end
        # Needs refactoring.
        return _build.id unless _build&.ledger.present?
        if _build&.ledger.debit!("Paid for #{_build&.payment_entity&.class&.name}: #{_build&.payment_entity&.number.presence || _build&.payment_entity&.id}", _build.amount.to_f - _build.tds_amount.to_f, _build)
          _build.id
        else
          _build&.ledger.errors.full_messages.each{|e| errors.add(:base, e.to_s)} if _build&.ledger.errors.present?
          raise ActiveRecord::Rollback 
        end
      end
    end
  end


  def credit_back_short_term_credit_ledger_balance!(amount=0.0)
    return unless credit_ledger.present?

    unless credit_ledger.credit!("Credited back from #{self&.class&.name}: #{self&.number.presence}", amount.to_f, self)
      credit_ledger.errors.full_messages.each{|e| errors.add(:base, e.to_s)}
    end
  end

  # definitions for payments & receipts w.r.t customer & receipts
  [:customer, :vendor, :mediator, :shipper].each do |role|
    define_method("#{role}_payments") { payments.where(:payor_id => send("#{role}_id")) }
    define_method("#{role}_receipts") { payments.where(:payee_id => send("#{role}_id")) }

    [:payments, :receipts].each do |type|
      define_method("total_#{role}_#{type}") { send("#{role}_#{type}").select{|p| p.active}.map(&:amount).sum.to_f }
      define_method("#{role}_#{type}_balance") { self.total_charge - self.total_advance_paid }
    end
  end

  def get_payment_payor(current_company)
    return self.try(:customer)
  end

  def get_payment_payee(current_company)
    return self.try(:vendor)
  end

  def get_receipt_payor(current_company)
    return self.try(:customer)
  end

  def get_receipt_payee(current_company)
    return self.try(:vendor)
  end

#  def payment_tids
#    vendor_facility&.payment_tids
#  end

  def payee_payment_accounts(current_user=nil)
    @payment_accounts = []
    @payment_accounts.push(vendor&.active_payee_payment_accounts&.map{|pa| ["#{vendor&.name} (#{pa.display_payment_account})" , pa.id ] } )

    current_user&.employed_by_id == vendor.id ?
                      @payment_accounts.push(current_user&.facility&.active_payee_payment_accounts&.map{|pa| ["#{pa&.payment_account_entity&.name} (#{pa.display_payment_account})" , pa.id ] } ) :
                      @payment_accounts.push(vendor_facility&.active_payee_payment_accounts&.map{|pa| ["#{pa&.payment_account_entity&.name} (#{pa.display_payment_account})" , pa.id ] } )

    @payment_accounts.flatten!(1)
    @payment_accounts.compact!
    @payment_accounts.size > 1 ? @payment_accounts.unshift(['Select Payment Account', 0]) : @payment_accounts
  end

  def valid_payee_payment_account_number(account_number)
    vendor&.active_payee_payment_accounts&.where(account_number: account_number).first.presence ||
      PaymentAccount.where(active: true, can_receive_into: true, account_number: account_number).where(payment_account_entity_type: "Facility", payment_account_entity_id: vendor&.facility_ids).first
  end

  def valid_payor_payment_account_number(account_number)
    customer&.active_payor_payment_accounts&.where(account_number: account_number).first.presence ||
      PaymentAccount.where(active: true, can_pay_from: true, account_number: account_number).where(payment_account_entity_type: "Facility", payment_account_entity_id: customer&.facility_ids).first
  end

  def payor_payment_accounts(current_user=nil)
    return @payor_payment_accounts if @payor_payment_accounts.present?
    @payor_payment_accounts = []
    @payor_payment_accounts.push(customer&.active_payor_payment_accounts&.map{|pa| ["#{customer&.name} (#{pa.display_payment_account})", pa.id] })

    current_user&.employed_by_id == customer.id ? 
            @payor_payment_accounts.push(current_user&.facility&.active_payor_payment_accounts&.map{|pa| ["#{pa&.payment_account_entity&.name} (#{pa.display_payment_account})", pa.id ]}) :
            @payor_payment_accounts.push(customer_facility&.active_payor_payment_accounts&.map{|pa| ["#{pa&.payment_account_entity&.name} (#{pa.display_payment_account})", pa.id ]})

    @payor_payment_accounts.flatten!(1)
    @payor_payment_accounts.compact!
    @payor_payment_accounts.size > 1 ? @payor_payment_accounts.unshift(['Select Payment Account', 0]) : @payor_payment_accounts
  end

  def ledgers_objs(current_company)
    return @ledgers_objs if @ledgers_objs.present?
    @ledgers_objs = []
    @ledgers_objs.push(customer&.active_ledgers(current_company)) if self.customer != current_company
    @ledgers_objs.push(vendor&.active_ledgers(current_company)) if self.vendor != current_company
    @ledgers_objs.blank? ? [] : @ledgers_objs.flatten!
  end

  def ledgers(current_company)
    return @ledgers if @ledgers.present?
    @ledgers = []
    @ledgers.push(customer&.active_ledgers(current_company)&.map{|l| ["#{customer&.name} (#{l.ledger_name})", l.id, l.current_balance] } ) if  self.customer != current_company 
    @ledgers.push(vendor&.active_ledgers(current_company)&.map{|l| ["#{vendor&.name} (#{l.ledger_name})", l.id , l.current_balance] } ) if self.vendor != current_company 
    @ledgers.flatten(1)
  end

  def event_template_priority_order(company_role_type)
    if company_role_type == EventNotificationSubscription::SERVICE_USER
      [customer_id, shipper_id, vendor_id].compact.uniq
    else
      [vendor_id, shipper_id].compact.uniq
    end
  end

  def customer_facilities(event=nil)
    [[customer_facility], [customer_facility], [customer&.primary_facility], [event.try(:event_location_facility, [customer_id])]]
  end

  def service_provider_facilities(event=nil)
    [[vendor_facility], [vendor_facility], [vendor&.primary_facility], [event.try(:event_location_facility, [vendor_id])]]
  end

  def all_events(user, from_time=nil, to_time=nil,event_count=nil)
    evnts = events
    evnts = events.select { |e| (from_time.blank? || e.created_at > from_time) && (to_time.blank? || e.created_at <= to_time) } if from_time.present? || to_time.present?
    evnts = evnts.sort_by(&:occurred_at)
    evnts = evnts.last(event_count) if event_count.present? && evnts.count >= event_count
    evnts
  end

  def get_invoice_xml_and_json(request_url)
    xml_op = invoice_print_xml(false, false, false, request_url)
    json_op = TranstechHelper.convert_xml_to_json(xml_op)
    [xml_op, json_op]
  end

  def detail_api_data(type=:customer, frmt=:xml, request_url ="")
    _xml = detail_api_xml(type, request_url)
    frmt == :xml ? _xml : TranstechHelper.convert_xml_to_json(_xml)
  end

  def set_payment_terms
    return if self.payment_terms.present?
    _payment_terms = contract.try(:payment_terms).presence ||
                       customer_facility.try(:payment_terms).presence ||
                       vendor_facility.try(:payment_terms).presence ||
                       contract.try(:invoice_to).try(:payment_terms).presence ||
                       contract.try(:invoice_from).try(:payment_terms).presence ||
                       customer.try(:payment_terms).presence ||
                       vendor.try(:payment_terms).presence
    self.payment_terms = _payment_terms if _payment_terms.present?
    set_invoice_due_date if _payment_terms.present?
  end

  def change_event_attributes
    ['number', 'vendor_facility_id', 'customer_facility_id', 'invoice_date', 'print_group',
     'invoice_addressline_1', 'invoice_addressline_2', 'invoice_addressline_3', 'invoice_city', 'invoice_state', 'invoice_pincode',
     'additional_notes_1', 'additional_notes_2', 'additional_notes_3', 'customer_ref_number']
  end

  def create_attributes_modified_event
    return if self.can_recompute_tax_changed?
    invoice_service_modified_event

    changed_attrs_array = self.changes.select{|k,v| v.compact.uniq.detect(&:present?)}.keys
    generate_invoice_event!(description: "Invoice Payment Terms updated to #{payment_terms}") if changed_attrs_array.include?('payment_terms')

    mention_attrs = change_event_attributes.select { |ch| changed_attrs_array.include?(ch) }
    mention_attrs.delete('invoice_date') if mention_attrs.include?('invoice_date') && self.invoice_date_was.try(:to_date) == self.invoice_date.try(:to_date) 
    return if mention_attrs.blank? || updater_id.blank?

    description = mention_attrs.present? ? mention_attrs.map{|str| str == "number" ? "Vendor Invoice Number" : str.try(:titleize)  }.join(", ") + " is modified" : nil
    generate_invoice_event!({description: description})
  end

  def set_invoice_due_date
    self.due_date = invoice_date.to_date + actual_credit_days
  end

  def payment_terms_credit_days
    return nil unless payment_terms.present?
    category_name = payment_terms
    cc = CategoryCode.code_objects_for_name(category_name, CategoryCode::PAYMENT_TERMS, self.vendor).last
    cc&.reference_1.to_i if cc.present? && cc.reference_1.present?
  end

  def actual_credit_days
    @actual_credit_days ||= payment_terms_credit_days.presence || contract&.actual_credit_days.to_i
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

  def invoice_service_modified_event
    return if self.can_recompute_tax_changed?

    changed_attrs_array = self.changes.select{|k,v| v.compact.uniq.detect(&:present?)}.keys
    mention_attrs = ['override_pso_id','tax_exempt'].select{ |ch| changed_attrs_array.include?(ch) }
    return if mention_attrs.blank?

    _description = CategoryCode.where(id: reason_code_id).last.name if reason_code_id.present?
    _description = "#{_description}: ,#{notes}" if _description.present? && notes.present?
    _description = notes if !_description.present?

    generate_invoice_event!({description: "Tax Service  is modified. (#{_description})"}) if mention_attrs.include?('override_pso_id')

    if mention_attrs.include?('tax_exempt')
      description = tax_exempt ? "Invoice is marked  as tax exempt. (#{_description})" : "Invoice is marked as taxable. (#{_description})"
      generate_invoice_event!({description: description})
    end
  end

  def vendor_address_overridden?
    overridden_address? && vendor_payment?(shipx_customer)
  end

  def customer_address_overridden?
    overridden_address? && customer_invoice?(shipx_customer)
  end

# invoice_print_xml_data methods start
  def vendor_address_full_text
    get_print_address(vendor_address_overridden?, overridden_address_fields, vendor_address.try(:address))
  end

  def vendor_address_line1
    get_print_address(vendor_address_overridden?, invoice_addressline_1, vendor_address.try(:address_line1))
  end

  def vendor_address_line2
    get_print_address(vendor_address_overridden?, invoice_addressline_2, vendor_address.try(:address_line2))
  end

  def vendor_city
    get_print_address(vendor_address_overridden?, invoice_city, vendor_address.try(:city_name).split(',').first)
  end

  def vendor_city_name
    get_print_address(vendor_address_overridden?, [invoice_city, invoice_state], vendor_address.try(:city_name))
  end

  def vendor_state
    get_print_address(vendor_address_overridden?, invoice_state, vendor_address.try(:state))
  end

  def vendor_state_code
    get_print_address(vendor_address_overridden?, State.code_for(invoice_state), vendor_address.try(:state_code))
  end

  def vendor_pin
    get_print_address(vendor_address_overridden?, invoice_pincode, vendor_address.try(:pin))
  end

  def customer_address_full_text
    get_print_address(customer_address_overridden?, overridden_address_fields, customer_address.try(:address))
  end

  def  customer_address_line1
    get_print_address(customer_address_overridden?, invoice_addressline_1, customer_address.try(:address_line1))
  end

  def customer_address_line2
    get_print_address(customer_address_overridden?, invoice_addressline_2, customer_address.try(:address_line2))
  end

  def customer_city
    get_print_address(customer_address_overridden?, invoice_city, customer_address.try(:city_name)&.split(',')&.first)
  end

  def customer_city_name
    get_print_address(customer_address_overridden?, [invoice_city, invoice_state], customer_address.try(:city_name))
  end

  def customer_state
    get_print_address(customer_address_overridden?, invoice_state, customer_address.try(:state))
  end

  def customer_state_code
    get_print_address(customer_address_overridden?, State.code_for(invoice_state), customer_address.try(:state_code))
  end

  def  customer_pin
    get_print_address(customer_address_overridden?, invoice_pincode, customer_address.try(:pin))
  end

  def customer_gst_number
    #is_generic_customer_invoice? ? transport_orders.first.try(:generic_customer_invoice_number) : 
    read_attribute(:customer_gst_number).presence || customer_address.try(:gst_no)
  end

  def vendor_gst_number
    read_attribute(:vendor_gst_number).presence || vendor_address.try(:gst_no)
  end 

  def gst_reverse_charge?
    Gst.gst_reverse_charge?(contract.try(:provided_service), invoice_date)
  end

  def cgst_percentage
    Gst.tax_based_on(RatingRule::CGST_TAX, self, invoice_service) ? Gst.cgst(invoice_service, invoice_date) : 0.0 if contract.present?
  end

  def sgst_percentage
    Gst.tax_based_on(RatingRule::SGST_TAX, self, invoice_service) ? Gst.sgst(invoice_service, invoice_date) : 0.0 if contract.present?
  end

  def igst_percentage
    Gst.tax_based_on(RatingRule::IGST_TAX, self, invoice_service) ? Gst.igst(invoice_service, invoice_date) : 0.0 if contract.present?
  end

  def utgst_percentage
    Gst.tax_based_on(RatingRule::UTGST_TAX, self, invoice_service) ? Gst.utgst(invoice_service, invoice_date) : 0.0 if contract.present?
  end

  def contract_service_name
    contract.try(:service).try(:name)
  end

  def contract_service_option
    contract.try(:provided_service_option).try(:service_option).try(:name)
  end

  def contract_service_code
    contract.try(:service).try(:code)
  end

  def contract_service_description
    contract.try(:service).try(:description)
  end

  def invoice_service_name
    invoice_service&.name
  end

  def invoice_service_option
    invoice_provided_service_option.try(:service_option).try(:name).presence || contract_service_option.presence || provided_service_option&.service_option&.name
  end

  def invoice_service_code
    invoice_service&.code
  end

  def invoice_service_description
    invoice_service&.description
  end

  def shipper_company_id
    shipper.try(:id)
  end

  def shipper_company_code
    shipper.try(:code)
  end

  def customer_company_id
    customer.try(:id)
  end

  def customer_company_code
    customer.try(:code)
  end

  def bill_from_facility_name
    vendor_facility.try(:name)
  end

  def bill_from_facility_id
    vendor_facility.try(:id)
  end

  def bill_to_facility_id
    customer_facility.try(:id)
  end

  def bill_to_facility_code
    customer_facility.try(:code)
  end

  def bill_to_facility_name
    customer_facility.try(:name)
  end

  def customer_facility_gst_no
    customer_facility.try(:gst_no)
  end

  def customer_facility_tan_no
    customer_facility&.tan_no.presence || customer&.primary_facility&.tan_no
  end

  def vendor_company_id
    vendor.try(:id)
  end

  def vendor_company_code
    vendor.try(:code)
  end

  def vendor_facility_id
    vendor_facility.try(:id)
  end

  def vendor_facility_code
    vendor_facility.try(:code)
  end

  def vendor_facility_gst_no
    vendor_facility.try(:gst_no)
  end

  def contract_name
    contract.try(:name)
  end

  def cost_center
    read_attribute(:cost_center).presence || contract.try(:cost_center)
  end

  def profit_center
    contract.try(:profit_center)
  end

  def business_area
    contract.try(:business_area)
  end

  def customer_accounting_category
    customer.try(:accounting_category)
  end

  def vendor_accounting_category
    vendor.try(:accounting_category)
  end

  # invoice_print_xml_data methods end

  def recompute_tax
    return if skip_recompute_tax || transport_orders.blank?
    return unless can_recompute_tax? & editable?
    self.update_attributes(can_recompute_tax: false)
    if SidekiqWorker.is_worker_active?(OfflineRecomputeTaxWorker)
      Rails.logger.info("Invoice---recompute_tax---OfflineRecomputeTaxWorker---")
      OfflineRecomputeTaxWorker.perform_async(self.id)
    else
      Rails.logger.info("Invoice---recompute_tax---DelayedJob---")
      self.send_later(:offline_recompute_tax)
    end
  end

  def assign_gst_number
    if self.customer_facility_id_changed? 
      if !self.customer_gst_number_changed? || self.read_attribute(:customer_gst_number).blank?
        self.customer_gst_number = self.customer_facility.present? ? self.customer_facility.gst_no : self.read_attribute(:customer_gst_number)
      end
    end

    if self.vendor_facility_id_changed?
      if !self.vendor_gst_number_changed? || self.read_attribute(:vendor_gst_number).blank?
        self.vendor_gst_number = self.vendor_facility.present? ? self.vendor_facility.gst_no : self.read_attribute(:vendor_gst_number)
      end
    end
  end

  def offline_recompute_tax    
    # before_tax = transport_orders.first.try(:charges)
    # transport_orders.first.try(:delete_and_recompute_tax_charges)
    # after_tax  = TransportOrder.find_by_id(transport_orders.first.try(:id)).try(:charges)
    return unless editable?
      transport_orders.each do |tro|
        TransportOrder.transaction do
          tro.delete_and_recompute_tax_charges
        end
      end
    self.update_attributes(can_recompute_tax: true)
  end

  def to_pay?
    @to_pay ||= transport_orders.first.try(:to_pay?)
  end

  def prepaid?
    @prepaid ||= transport_orders.first.try(:is_prepaid_lr?)
  end

  def pod_transport_orders
    pod_transport_orders = []
    challans = []
    pod_transport_orders += transport_orders.where(type: 'Lr').all
    challans += transport_orders.where(type: 'Challan').all
    pod_transport_orders += TripOrder.where(:invoice_id => id).includes(manifest: [:manifest_lrs, :lrs]).map{|to| to.lrs}.flatten
    avo = attached_vehicle_orders.preload(:transport_orders).map{|avo| avo.transport_orders}.flatten
    pod_transport_orders += avo.select{|to| to.type == 'Lr'}
    challans += avo.select{|to| to.type == 'Challan'}
    challans.each do |ch|
      pod_transport_orders += ch.pod_transport_orders
    end
    pod_transport_orders.uniq
  end

  def delete_pod_attachments
    attachments.where(:document_type => Attachment::POD_ZIP_DOCUMENT_TYPE).destroy_all
  end

  # def pod_zip_attachment
  #   attachments.where(document_type: Attachment::POD_ZIP_DOCUMENT_TYPE)
  # end

  def pod_zip_attachment_url
    URI.join(ShipxConfig::CURRENT_HOST_NAME_HTTPS, pod_zip_attachment.last&.document_url).to_s  if pod_zip_attachment.present? &&  ShipxConfig::CURRENT_HOST_NAME_HTTPS.present?
  end

  def prepare_pods_zip
    generate_invoice_event!({event_type: Event::GENERAL, description: "Invoice POD Zip creation started"})

    begin
      zip_file_name = Rails.root.join('tmp', "invoice-#{number}-pods-#{Time.now.strftime('%Y%m%d%H%M%S')}.zip")
      count_files_added_in_zip = PodsToZipHelper.add_pods_to_zip_file(pod_transport_orders, zip_file_name)

      if count_files_added_in_zip <= 0
        generate_invoice_event!({event_type: Event::GENERAL, description: "Invoice POD Zip creation completed. No files to add"})
      else
        zip_file = File.open(zip_file_name)
        # Already deleted in contorller. But taking extra precaution.
        delete_pod_attachments

        attachment = self.attachments.build(document_type: Attachment::POD_ZIP_DOCUMENT_TYPE, document: zip_file)
  #      attachment = Attachment.new
  #      attachment.document_file_name = File.basename(zip_file)
  #      attachment.document_content_type = "application/zip"
  #      attachment.document_type = Attachment::POD_ZIP_DOCUMENT_TYPE
  #      attachment.attachable_id = id
  #      attachment.attachable_type = "Invoice"
  #      attachment.document = zip_file

        if attachment.save!
          generate_invoice_event!({event_type: Event::GENERAL, description: "Invoice POD Zip creation completed. \n PODs added: #{count_files_added_in_zip.to_s}, Total Lrs / Challans: #{pod_transport_orders.size}"})
        else
          generate_invoice_event!({event_type: Event::GENERAL, description: "Error while creating pods zip. Please contact support"})
        end
      end
      self.pod_zip_in_progress = false
      save!
    ensure
      File.delete(zip_file_name) if File.exist?(zip_file_name)
    end
  end
  def delete_signed_pdf_attachments
     attachments.where(:document_type => Attachment::DIGITAL_SIGNED_DOCUMENT_TYPE).destroy_all
  end

  def signed_pdf_attachment
    attachments.where(document_type: Attachment::DIGITAL_SIGNED_DOCUMENT_TYPE).last
  end

  def signed_pdf_atttachment_url
    URI.join(ShipxConfig::CURRENT_HOST_NAME_HTTPS, signed_pdf_attachment&.document_url).to_s  if signed_pdf_attachment.present? &&  ShipxConfig::CURRENT_HOST_NAME_HTTPS.present?
  end

  # this was the old method because it not write the file properly
  def generate_pdf_old(print_xml, companies)
    
    file_name = "#{number.presence || shipx_reference.presence || 'invoice'}.pdf"
    file_name = file_name.gsub(/\//, "_")
    pdf_file = PdfHelper.generate_pdf(print_template, print_xml, companies, print_group, invoice_date)
    unsigned_pdf = Rails.root.join('tmp',file_name)
    File.open(unsigned_pdf, 'wb') do |file|
      file << pdf_file
    end
    unsigned_pdf
  end

  # this was the new code we wrote added and tested successfully in prod
  def generate_pdf(print_xml, companies)
    Rails.logger.info("[PDF] Starting PDF generation for number=#{number} shipx_reference=#{shipx_reference}")

    file_name = "#{number.presence || shipx_reference.presence || 'invoice'}.pdf"
    file_name = file_name.gsub(/[^0-9A-Za-z.\-]/, "_")
    Rails.logger.debug("[PDF] Sanitized file name: #{file_name}")

    Rails.logger.info("[PDF] Calling PdfHelper.generate_pdf...")
    pdf_binary = PdfHelper.generate_pdf(print_template, print_xml, companies, print_group, invoice_date)
    Rails.logger.info("[PDF] PdfHelper.generate_pdf completed")

    if pdf_binary.nil? || !pdf_binary.is_a?(String)
      Rails.logger.error("[PDF] PDF generation returned invalid data: #{pdf_binary.inspect}")
      raise "PDF generation failed"
    end

    if !pdf_binary.start_with?('%PDF')
      Rails.logger.error("[PDF] Generated file does not start with '%PDF'. First 50 chars: #{pdf_binary[0..50]}")
      raise "Invalid PDF data"
    end

    unsigned_pdf_path = Rails.root.join('tmp', file_name)
    Rails.logger.info("[PDF] Saving PDF to: #{unsigned_pdf_path}")

    begin
      File.open(unsigned_pdf_path, 'wb') do |file|
        file.write(pdf_binary.force_encoding('ASCII-8BIT'))
      end
      Rails.logger.info("[PDF] PDF saved successfully at #{unsigned_pdf_path}")
    rescue => e
      Rails.logger.error("[PDF] Failed to save PDF: #{e.message}")
      raise
    end

    unsigned_pdf_path
  end

  def sign_invoice_pdf(current_user, current_company_id)
    raise ShipxException.new("Digital signature adapter is not configured", self) unless digital_signature_adapter.present?

    # If company is FESOB, use special sign-before-POD logic
    # revert the fesob logic due to the digital sign valid issue.
    # if customer&.code.to_s.casecmp('fesob').zero?
    #   Rails.logger.info("[FESOB MODE] Using custom signing logic for company code = fesob")
    #   return sign_invoice_pdf_fesob(current_user, current_company_id)
    # end

    if current_user.has_privilege?('sign_invoice') && can_digitally_sign?
      print_xml, companies = xml_and_companies_for_invoice_print(current_company_id, include_pod_zip_in_email=false)
      unsigned_pdf = generate_pdf(print_xml, companies)
      raise ShipxException.new("Generated invoice PDF not found. Please try again!", self) unless unsigned_pdf.present? && File.exist?(unsigned_pdf)
      additional_info = {
                          user: current_user,
                          reference: number,
                          document_type: "INVOICE",
                          customer: customer,
                        }
      Rails.logger.info "sign_invoice_pdf >> invoice.rb >> additional_info:#{additional_info.inspect} number:#{number}, customer: #{customer.inspect}"
      signed_pdf = digital_signature_adapter.sign_pdf(unsigned_pdf, additional_info)
      if signed_pdf && File.exist?(signed_pdf)
        delete_signed_pdf_attachments
        attachment = self.attachments.build(document_type: Attachment::DIGITAL_SIGNED_DOCUMENT_TYPE, document: File.open(signed_pdf))
        if attachment.save!
          generate_invoice_event!({event_type: Event::GENERAL, description: "Invoice PDF Signed."})
          DocumentSignAudit.create(attachment_id: attachment.id, 
                                adapter_name: digital_signature_adapter&.class&.name,
                                certificate_used: digital_certificate_file_name, 
                                date_signed: Date.today,
                                creator_id: current_user&.id,
                                updater_id: current_user&.id)
        else 
          generate_invoice_event!({event_type: Event::GENERAL, description: "Error while signing pdf. Please contact support"})
        end
        File.delete(signed_pdf) 
      end
      File.delete(unsigned_pdf) if unsigned_pdf && File.exist?(unsigned_pdf)
    end
  end

  # Sub-method for FESOB: Signs invoice before POD section
  def sign_invoice_pdf_fesob(current_user, current_company_id)
    if current_user.has_privilege?('sign_invoice') && can_digitally_sign?
      Rails.logger.info("[FESOB][STEP 1] Generating XML for invoice")
      print_xml, companies = xml_and_companies_for_invoice_print(current_company_id, include_pod_zip_in_email=false)
      raise ShipxException.new("Invoice XML not generated", self) unless print_xml.present?

      Rails.logger.info("[FESOB][STEP 2] Generating unsigned invoice PDF")
      unsigned_invoice_pdf = generate_pdf(print_xml, companies)
      raise ShipxException.new("Invoice PDF generation failed", self) unless unsigned_invoice_pdf.present? && File.exist?(unsigned_invoice_pdf)

      # Detect POD split
      Rails.logger.info("[FESOB][STEP 3] Detecting where invoice ends and POD starts")
      pod_nodes = Nokogiri::XML(print_xml).xpath('//pod-attachment')
      pdf = CombinePDF.load(unsigned_invoice_pdf)
      total_pages = pdf.pages.count
      invoice_end_page = [total_pages - pod_nodes.count, 1].max
      Rails.logger.info("[FESOB][STEP 3] Total pages: #{total_pages}, Invoice ends at: #{invoice_end_page}")

      # Split PDF
      invoice_pdf = CombinePDF.new
      pod_pdf = CombinePDF.new
      pdf.pages.each_with_index { |page, i| i < invoice_end_page ? invoice_pdf << page : pod_pdf << page }

      invoice_part_path = Rails.root.join("tmp", "invoice_part_#{SecureRandom.hex(4)}.pdf").to_s
      pod_part_path = Rails.root.join("tmp", "pod_part_#{SecureRandom.hex(4)}.pdf").to_s
      invoice_pdf.save(invoice_part_path)
      pod_pdf.save(pod_part_path)
      Rails.logger.info("[FESOB][STEP 4] Split complete: invoice=#{invoice_part_path}, pod=#{pod_part_path}")

      # Sign only invoice part
      additional_info = { user: current_user, reference: number, document_type: "INVOICE", customer: customer }
      signed_invoice_pdf = digital_signature_adapter.sign_pdf(invoice_part_path, additional_info)
      raise ShipxException.new("Signed invoice PDF not generated", self) unless signed_invoice_pdf.present? && File.exist?(signed_invoice_pdf)

      Rails.logger.info("[FESOB][STEP 5] Invoice part signed: #{signed_invoice_pdf}")

      # Merge signed + pod
      final_pdf = CombinePDF.new
      final_pdf << CombinePDF.load(signed_invoice_pdf)
      final_pdf << CombinePDF.load(pod_part_path) if File.exist?(pod_part_path)

      final_pdf_path = Rails.root.join("tmp", "final_invoice_with_pods_#{SecureRandom.hex(4)}.pdf").to_s
      final_pdf.save(final_pdf_path)
      Rails.logger.info("[FESOB][STEP 6] Final merged PDF saved at #{final_pdf_path}")

      # Attach
      delete_signed_pdf_attachments
      attachment = self.attachments.build(document_type: Attachment::DIGITAL_SIGNED_DOCUMENT_TYPE, document: File.open(final_pdf_path))
      if attachment.save!
        generate_invoice_event!({ event_type: Event::GENERAL, description: "Invoice PDF signed (before PODs)." })
        DocumentSignAudit.create(
          attachment_id: attachment.id,
          adapter_name: digital_signature_adapter&.class&.name,
          certificate_used: digital_certificate_file_name,
          date_signed: Date.today,
          creator_id: current_user&.id,
          updater_id: current_user&.id
        )
        Rails.logger.info("[FESOB][STEP 7] Final merged PDF attached successfully")
      else
        Rails.logger.error("[FESOB][STEP 7] Failed to attach final merged PDF")
        generate_invoice_event!({ event_type: Event::GENERAL, description: "Error attaching signed PDF" })
      end

      # Cleanup
      [unsigned_invoice_pdf, signed_invoice_pdf, invoice_part_path, pod_part_path, final_pdf_path].compact.each do |f|
        File.delete(f) if File.exist?(f)
        Rails.logger.info("[FESOB][CLEANUP] Deleted temporary file: #{f}")
      end

      Rails.logger.info("[FESOB COMPLETED] Signature placed before POD section successfully.")
    end
  end

  def generate_pdf_and_send_email(email_ids, current_company_id, current_user, include_pod_zip_in_email=false)
    
    print_xml, companies = xml_and_companies_for_invoice_print(current_company_id, include_pod_zip_in_email)
    email_subject = "Freight Invoice Number #{number.presence || id.presence} from #{vendor_name.titleize}"
    file_name = "#{number.presence || shipx_reference.presence || 'invoice'}.pdf"
    attachments = Hash.new

    if current_user.has_privilege?('sign_invoice') && signed_pdf_attachment.present?
      attachments[file_name] = signed_pdf_attachment.extract_contents
    else
       unsigned_pdf = generate_pdf(print_xml, companies) 
       attachments[file_name] = File.read(unsigned_pdf)
       File.delete(unsigned_pdf) if unsigned_pdf && File.exist?(unsigned_pdf)
    end
     
    email_content = PdfHelper.generate_email_body(email_template, print_xml, companies, print_group, invoice_date)
    NotificationMailer.mail_with_attachments(self, email_ids, email_subject, email_content, attachments).deliver
    generate_invoice_event!({event_type: Event::GENERAL, description: "Invoice emailed to: #{email_ids.join(', ')}", reported_by: current_user.name, creator: current_user.id})
   
  end


  def pdf_line(current_company_id, current_user, content='')
    if current_company_id == shipper_id
      print_xml = vendor_print_xml
      companies = [vendor_id, shipper_id].compact.uniq
    else
      print_xml = customer_print_xml
      companies = [shipper_id, vendor_id].compact.uniq
    end
    content = PdfHelper.generate_pdf_string(print_template, print_xml, companies, print_group, invoice_date, content)
  end

  
  def self.email_content_for_bulk_invoices(current_company_id, send_pod_zip_link=false, invoices)
    if current_company_id == invoices&.first&.shipper_id
      print_xml = self.vendor_bulk_invoices_print_xml(send_pod_zip_link, invoices)
      companies = [invoices.first&.vendor_id, invoices&.first&.shipper_id].compact.uniq 
    else
      print_xml = self.customer_bulk_invoices_print_xml(send_pod_zip_link, invoices)
      companies = [invoices&.first&.shipper_id, invoices&.first&.vendor_id].compact.uniq
    end
    email_content = PdfHelper.generate_email_body(self.bulk_invoice_email_template, print_xml, companies, invoices&.first&.print_group)
  end

  def self.email_bulk_invoices(params, current_company_id, current_user)
    invoices = Invoice.where(id: params[:invoice_list_ids])
    Rails.logger.info("Aishwarya250:: params: #{params}, company: #{current_company_id}, user: #{current_user}, invoices: #{invoices} ")
    return if invoices.size == 0 || current_company_id.blank? || current_user.blank?
    email_subject = "Bulk Invoices "
    send_pod_zip_link = params[:include_pod_zip_in_email]
    #email_content = invoices.first.email_content_for_bulk_invoices(current_company_id)
    email_content = self.email_content_for_bulk_invoices(current_company_id, send_pod_zip_link, invoices)
    attachments = Hash.new
    content = ''
    invoices.each do |i|
      i.generate_e_invoice_qrcode if i.e_invoice_code.present?
      content = i.pdf_line(current_company_id, current_user, content)
      content += ' <p style="page-break-before: always"/> '
    end
    attachments["bulk_invoice.pdf"] = PdfHelper.prepare_pdf(content)
    NotificationMailer.mail_with_attachments(self, params[:email], email_subject, email_content, attachments).deliver
  end

  def shipx_customer_id
    shipx_customer.try(:id)
  end

  def shipx_customer
    @shipx_customer ||= case
                        when ShipxCustomer.company_ids.include?(shipper_id) then shipper
                        when ShipxCustomer.company_ids.include?(customer_id) then customer
                        else vendor
                        end
  end

  def service
    provided_service_option.try(:service)
  end

  def overridden_service
    invoice_provided_service_option.try(:service)
  end

  def hsn_code
    service.try(:code)
  end

  def hsn_description
    service.try(:description)
  end

  def prepared_at
    events.where(event_type: Event::PREPARED).try(:first).try(:occurred_at)
  end

  def closed_at
    events.where(event_type: Event::CLOSED).try(:last).try(:occurred_at)
  end

  def revision_count
    events.where(event_type:Event::REVISE).count
  end

  def customer_facility_address
    customer_facility.try(:address)
  end

  def customer_facility_city
    customer_facility.try(:city)
  end

  def customer_facility_state
    customer_facility.try(:state)
  end

  def vendor_facility_address
    vendor_facility.try(:address)
  end

  def vendor_facility_city
    vendor_facility.try(:city)
  end

  def vendor_facility_state
    vendor_facility.try(:state)
  end

  def create_delete_analytics_job
    return unless Rails.application.config.analytics_enabled && shipx_customer.try(:analytics_enabled?)
    AnalyticsJob.create(entity_id: self.id, entity_type: 'Invoice', shipx_cust_id: shipx_customer.try(:id), status: AnalyticsJob::DELETE_OPEN, true_entity_type: 'Invoice')
  end

  def trigger_analytics_job_for_analytics_invoice
    return unless Rails.application.config.analytics_enabled && analytics_invoice.try(:needs_analytics_trigger?)
    analytics_invoice.trigger_analytics_job
  end

  def analytics_invoice
    @analytics_invoice = self
  end

  def needs_analytics_trigger?
    Rails.application.config.analytics_enabled && !@analytics_job_triggered && shipx_customer.try(:analytics_enabled?)
  end

  def trigger_analytics_job
    return unless needs_analytics_trigger?
    analytics_jobs.create!(shipx_cust_id: shipx_customer_id, true_entity_type: 'Invoice', status: AnalyticsJob::OPEN)
    @analytics_job_triggered = true
  end

  def create_general_event(attrs, event_type = Event::GENERAL)
    emr_id = EventMasterRecord.find_by_entity_type_and_name(self.class.name, event_type).try(:id)
    return false if emr_id.blank?
    self.events.create!(:creator_id => attrs[:creator_id],
                        :event_type => event_type,
                        :event_master_record_id => emr_id,
                        :occurred_at => attrs[:occurred_at].presence || Time.now,
                        :description => attrs[:description])
  end

  def charges_summary_array(company)
    Rails.logger.info("KostyInvoice:::: => company #{company.id}")
    company_is_vendor = company == vendor
    charges_summary_array = []
    currency_code = company.shipx_customer.currency_code
    charges_summary_array.push(["Invoice Amount:  #{currency_code} " , total_invoice_amount.to_f])
    charges_summary_array.push(["Tax Amount:  #{currency_code} " , service_tax.to_f])
    charges_summary_array.push([company_is_vendor ? "Total Receivable:  #{currency_code} " : "Total Payable:  #{currency_code} " , total_charge.to_f])
    charges_summary_array.push(["insert_row_line"])
    charges_summary_array.push(["TDS Paid (#{total_tds_paid_percentage}%):  #{currency_code} ", total_tds_paid.to_f])
    charges_summary_array.push([company_is_vendor ? "Total Receipt (w/o TDS):  #{currency_code} " : "Total Payment (w/o TDS):  #{currency_code} " , total_advance_paid_without_tds.to_f])
    charges_summary_array.push([company_is_vendor ? "Total Receipt:  #{currency_code} " : "Total Payment:  #{currency_code} ", total_advance_paid.to_f])
    charges_summary_array.push(["insert_row_line"])
    charges_summary_array.push([company_is_vendor ? "Balance Receivable:  #{currency_code} " : "Balance Payable:  #{currency_code} ", company_is_vendor ? vendor_receipts_balance.to_f : customer_payments_balance.to_f ])
    charges_summary_array
  end

  def payment_entity_detail
    "Invoice: #{id} " +  ("(#{number})" if number.present?).to_s
  end

  def selectable_event_types
    EventMasterRecord.selectable_by_type('Invoice').where(name: eligible_event_types)
  end

  def eligible_event_types
    active_event_types = [Event::GENERAL]
    active_event_types << Event::POD_SUBMITTED if prepared? || submitted?
    active_event_types << Event::PHYSICAL_COPY_SUBMITTED if submitted?
    active_event_types
   end

   def payment_type
    contract.try(:payment_mode)
   end

   def can_cancel_invoice?
    !submitted? && !closed? && !canceled? && has_cancelable_payments?
   end

   def has_cancelable_payments?
     payments.blank? || payments.select(&:cancel_payment_entry_allowed?) == payments.select(&:active?)
   end

   def customer_pan_number
     customer_facility.try(:tin).presence || customer.try(:pan_number)
   end

   def vendor_pan_number
     vendor_facility.try(:tin).presence || vendor.try(:pan_number)
   end

   def check_book_closure_date?
    self.vendor.customer_book_closure_date.blank? || self.invoice_date > self.vendor.customer_book_closure_date
   end

   def document_types(current_company_id, ignore_status_check=false)
    _document_types = Attachment.document_types_for('Invoice',current_company_id)
    _document_types = _document_types.reject { |dt| Attachment::DIGITAL_SIGNED_DOCUMENT_TYPE == dt } # cannot attach digitally signed document normally
    _document_types
   end

   def uneditable?
    !editable?
   end

   def provided_service
     provided_service_option&.provided_service
   end

  def eligible_short_term_credit_ledgers_for(current_company)
    ledgers = []
    ledgers.push(customer.active_ledgers_for_type(current_company, Ledger::SHORT_TERM_CREDIT)) if customer.present?
    ledgers.push(current_company.active_facility_ledgers_for_type(Ledger::SHORT_TERM_CREDIT)) if current_company.present?
    ledgers.flatten.compact.uniq.map { |l| [l.display_name, l.id, l.current_balance.to_f] }  
  end

  def mark_as_short_term_credit_with_error_handling(_ledger=nil, current_user=nil)
    begin
      mark_as_short_term_credit!(_ledger, current_user)
    rescue Exception => e
      errors.clear
      errors.add(:base, e.message)
    end
  end

  def mark_as_short_term_credit!(_ledger, current_user)
    return if total_balance_payable.to_f <= 0.0  
    raise ShipxException.new("Invalid Ledger.", self) unless _ledger.present? && _ledger.company_id == current_user.company_id  
    raise ShipxException.new("Credit Ledger is already present.", self) if credit_ledger.present?

      Invoice.transaction do
        self.update_attributes!(credit_ledger_id: _ledger.id)
        unless credit_ledger.debit!("Debited for #{self.class&.name}: #{self.number.presence}", self.total_balance_payable.to_f, self)
          raise ShipxException.new(credit_ledger.errors.full_messages.join(","), self)
        end
        generate_invoice_event!({event_type: Event::SHORT_TERM_CREDIT, description: "Invoice marked for Short Term Credit with #{self&.credit_ledger.ledger_name} Wallet"})
        if !submitted?
          raise ShipxException.new(self.errors.full_messages.join(","), self) unless self.submit!(current_user.company)
        end
        return true
      end
  end


  def reverse_short_term_credit!(current_user=nil)
    raise ShipxException.new("Invoice is closed already.", self) if self.closed?
    raise ShipxException.new("Credit Ledger is not present.", self) unless credit_ledger.present?

    Invoice.transaction do 
      unless credit_ledger.credit!("Short Term Credited back from #{self&.class&.name}: #{self&.number.presence}", self.total_balance_payable.to_f, self)
        raise ShipxException.new(credit_ledger.errors.full_messages.join(","), self)
      end

      attrs = {
              creator_id: current_user.try(:id),
              occurred_at: Time.now,
              event_location_facility_id: current_user.facility.try(:id),
              event_location: current_user.facility.try(:full_name),
              description: "Invoice ##{self&.number} - Reverse Short Term Credit!"
                }
      create_general_event(attrs)
    end

  self.update_attributes!(credit_ledger_id: nil)
  end

  def get_facility_for_task(facility_type = nil, company = nil)
    return unless facility_type.present?
    if facility_type == 'Bill Processing'
     contract&.bill_processing_facility
   elsif facility_type == 'Bill From/ Bill To'
     [contract&.invoice_from, contract&.invoice_to, vendor_facility, customer_facility].detect { |f| company&.facilities.include?(f) } if company.present?
    else
      company&.primary_facility
    end
  end

  def self.credit_or_debit_reasoncode(type, company_id, is_transport_order_required, invoice_required=false)
    Invoice.credit_or_debit_reasoncode_for(type, company_id, is_transport_order_required, invoice_required)
  end

  def reason_for_credit_debit_notes
    CategoryCode.find_by_id(credit_or_debit_reason_code.presence).try(:name)
  end

  def self.credit_or_debit_reasoncode_for(type, company_id, is_transport_order_required, invoice_required)
    types = [type, "All Notes"].flatten.compact.uniq.map(&:upcase)

    category_codes = CategoryCode.code_objects_for("CreditDebitNoteReasonCode", company_id).
                      select{|dt| types.include?(dt.reference_1.to_s.upcase)}.
                      select{|dt| dt.reference_3 == is_transport_order_required}

    invoice_required == true ?
        category_codes.select{|dt| dt.reference_2 == "Yes"}.
        map { |f| [id: f.id, name: f.name ]}.compact :
        category_codes.map { |f| [id: f.id, name: f.name ]}.compact

  end

  def possible_recovery_option_name
    CategoryCode.find_by_id(possible_recovery_option.presence).try(:name)
  end

  def self.possible_recovery_options(company_id)
    CategoryCode.code_objects_for("PossibleRecoveryOption", company_id).
      map { |c| [c.name + " ", c.id] }.compact
  end

  def vendor_payment_account
    return @vendor_payment_account if @vendor_payment_account_fetched
    @vendor_payment_account_fetched = true
    @vendor_payment_account = vendor_facility&.payment_accounts&.first.presence ||
                              vendor_facility&.area_office&.payment_accounts&.first.presence ||
                              vendor_facility&.regional_office&.payment_accounts&.first.presence
  end

  def bill_processing_facility_receipt_account
    contract&.bill_processing_facility&.payment_accounts&.where(can_receive_into: true, active: true)&.first
  end

  def is_invoice_required_for_credit_or_debit_note?
    return unless credit_or_debit_reason_code.present?

    cc = CategoryCode.where(category: CategoryCode::CREDIT_OR_DEBIT_REASON_CODE, name: reason_for_credit_debit_notes).where(company_id: CategoryCode.category_code_companies(self.shipx_customer)).last 
    cc.present? && cc.require_invoice_for_credit_debit_note?
  end

  def is_transport_order_required_for_credit_or_debit_note?
    return unless credit_or_debit_reason_code.present?

    cc = CategoryCode.where(category: CategoryCode::CREDIT_OR_DEBIT_REASON_CODE, name: reason_for_credit_debit_notes).where(company_id: CategoryCode.category_code_companies(self.shipx_customer)).last 
    cc.present? && cc.reference_3.present? && cc.reference_3.downcase == "yes"
  end

  def credit_or_debit_notes
    ssos = supplementary_service_orders.select{|sso| sso.is_credit_debit_service?}
    notes = ssos.map{|sso| sso.customer_supplementary_service_order_bill.present? ? sso.customer_supplementary_service_order_bill : sso.vendor_supplementary_service_order_bill}.compact.map{|sobill| sobill.invoice}.compact.sort_by(&:created_at)
  end 

  def is_credit_or_debit_note_against_invoice?
    return unless credit_or_debit_reason_code.present?
    return is_invoice_required_for_credit_or_debit_note? && !is_transport_order_required_for_credit_or_debit_note?
  end

  def can_allow_more_than_invoice_for_credit_or_debit_note?
    return unless credit_or_debit_reason_code.present?

    cc = CategoryCode.where(category: CategoryCode::CREDIT_OR_DEBIT_REASON_CODE, name: reason_for_credit_debit_notes).where(company_id: CategoryCode.category_code_companies(self.shipx_customer)).last 
    cc.present? && cc.reference_4.present? &&  cc.reference_4.downcase == "yes"
  end

  def can_allow_edit_tan_no
     return !customer.nil? && !customer&.is_consumer? 
  end

  def display_tan_no?(current_company)
    return (self.vendor_id == current_company&.id) && (self.vendor_id != self.customer_id) 
  end

  def validate_bill_from_and_bill_to_credit_or_debit_note?(to)
    return unless is_transport_order_required_for_credit_or_debit_note? 
    
    to = to.is_a?(Manifest) ? to&.trip_order : to

    return true if self.vendor_facility != to&.invoice&.vendor_facility
    return true if self.customer_facility !=  to&.invoice&.customer_facility
  end

  def add_to_and_create_sso_bills(to_id, charges_attrs={}, current_company)
    Invoice.shipx_transaction do
      begin  
        to = TransportOrder.find_by_id(to_id)
 
        total_charges_amount = charges_attrs.map{|k,v| v.to_i}.sum
        to_tot_invoice_amount = to&.total_invoice_amount

        if to.is_a?(TripOrder)
          to = to&.manifest
        end
        parent_transport_orders_ids = self&.transport_orders.map(&:supplementary_service_order).map(&:provided_for).map(&:id)

        raise ShipxException.new("It should be Credit/Debit Note") unless Invoice::INVOICE_CREDIT_DEBIT_TYPES.include? invoice_type
        raise ShipxException.new("Consignment/Trip/Challan Number is already added", self) if parent_transport_orders_ids.include? to.id.to_i
        raise ShipxException.new("Consignment/Trip/Challan Number is required", self) if to_id.nil?
        raise ShipxException.new("Credit/Debit Amount cannot be more than original invoice amount", self) if !is_invoice_required_for_credit_or_debit_note? && !can_allow_more_than_invoice_for_credit_or_debit_note? && total_charges_amount.to_f > to_tot_invoice_amount.to_f
        raise ShipxException.new("Bill from/ Bill to should match original invoice Bill from/ Bill to", self) if validate_bill_from_and_bill_to_credit_or_debit_note?(to)

        sso_attrs = build_sso_attrs(to, current_company)
        sso = SupplementaryServiceOrder.new(sso_attrs)
        sso.save!
        sso.end_service_order!("Complete Service on Create", DateTime.now)

        if sso.customer_supplementary_service_order_bill.present?
           sso.customer_supplementary_service_order_bill.update_attributes!(invoice_id: self.id)     
           sso.customer_supplementary_service_order_bill.update_charges_credit_or_debit_note(charges_attrs) 
        elsif sso.vendor_supplementary_service_order_bill.present?
           sso.vendor_supplementary_service_order_bill.update_attributes!(invoice_id: self.id) 
           sso.vendor_supplementary_service_order_bill.update_charges_credit_or_debit_note(charges_attrs) 
        end          
      rescue Exception => e
        self.errors.add(:base, e.message)
        raise e
      end
    end
  end

  def add_invoice_and_create_sso_bills(org_inv_id, charges_attrs={}, current_company)
    Invoice.shipx_transaction do
      begin  
        inv = Invoice.find_by_id(org_inv_id)

        total_charges_amount = charges_attrs.map{|k,v| v.to_i}.sum
        inv_tot_invoice_amount = inv&.total_invoice_amount

        raise ShipxException.new("It should be Credit/Debit Note") unless Invoice::INVOICE_CREDIT_DEBIT_TYPES.include? invoice_type
        raise ShipxException.new("Credit/Debit Amount cannot be more than original invoice amount", self) if !is_invoice_required_for_credit_or_debit_note? && !can_allow_more_than_invoice_for_credit_or_debit_note? && total_charges_amount.to_f > inv_tot_invoice_amount.to_f

        sso_attrs = build_sso_attrs(inv, current_company)
        sso = SupplementaryServiceOrder.new(sso_attrs)
        sso.save!
        sso.end_service_order!("Complete Service on Create", DateTime.now)

        if sso.customer_supplementary_service_order_bill.present?
           sso.customer_supplementary_service_order_bill.update_attributes!(invoice_id: self.id)     
           sso.customer_supplementary_service_order_bill.update_charges_credit_or_debit_note(charges_attrs) 
        elsif sso.vendor_supplementary_service_order_bill.present?
           sso.vendor_supplementary_service_order_bill.update_attributes!(invoice_id: self.id) 
           sso.vendor_supplementary_service_order_bill.update_charges_credit_or_debit_note(charges_attrs) 
        end          
      rescue Exception => e
        self.errors.add(:base, e.message)
        raise e
      end
    end
  end


  def create_sso_bills_credit_or_debit_note(charges_attrs, current_company)
    Invoice.shipx_transaction do
      begin  
        sso_attrs = {}
        sso_attrs['company_id'] = self.shipx_customer&.id
        sso_attrs['service_provider_id'] = self.vendor&.id
        sso_attrs['customer_id'] = self.customer.id
        sso_attrs['provided_service_option_id'] = self&.provided_service_option&.id
        sso_attrs['facility_id'] = self&.vendor_facility_id
        sso_attrs['customer_facility_id'] = self&.bill_to_facility_id
        sso_attrs['executed_facility_id'] = self&.vendor_facility_id
        sso_attrs['requested_completion_date'] =  Time.now 
        sso_attrs

        sso = SupplementaryServiceOrder.new(sso_attrs)
        sso.save!
        sso.end_service_order!("Complete Service on Create", DateTime.now)

        if sso.customer_supplementary_service_order_bill.present?
           sso.customer_supplementary_service_order_bill.update_attributes!(invoice_id: self.id)     
           sso.customer_supplementary_service_order_bill.update_charges_credit_or_debit_note(charges_attrs) 
        elsif sso.vendor_supplementary_service_order_bill.present?
           sso.vendor_supplementary_service_order_bill.update_attributes!(invoice_id: self.id) 
           sso.vendor_supplementary_service_order_bill.update_charges_credit_or_debit_note(charges_attrs) 
        end  


      rescue Exception => e
        self.errors.add(:base, e.message)
        raise e
      end
    end
  end

  def build_sso_attrs(to, current_company)
    if to.is_a?(Lr)
      provided_for_type = 'TransportOrder'
      facility_id = to.pickup_branch&.id
    elsif to.is_a?(Challan)
      provided_for_type = 'TransportOrder'
      facility_id = to.pickup_branch&.id
    elsif to.is_a?(Manifest) 
      provided_for_type = 'Manifest'
      facility_id = to&.trip_order.pickup_branch&.id
    elsif to.is_a?(TripOrder)
      provided_for_type = "Manifest"
      facility_id = to.pickup_branch&.id
      to = to.manifest
    elsif to.is_a?(Invoice)
      provided_for_type = "Invoice"
      facility_id = invoice_type == "customer" ? to.vendor_facility.id : to.customer_facility.id
    end
   
    service_provider_id = to.is_a?(Invoice) ? to.vendor.id : self.vendor&.id

    sso_attrs = {}
    sso_attrs['company_id'] = self.shipx_customer&.id
    sso_attrs['service_provider_id'] = service_provider_id
    sso_attrs['customer_id'] = self.customer.id
    sso_attrs['provided_service_option_id'] = self&.provided_service_option&.id
    sso_attrs['facility_id'] = facility_id
    sso_attrs['customer_facility_id'] = self&.bill_to_facility_id
    sso_attrs['executed_facility_id'] = facility_id
    sso_attrs['provided_for_type'] =  provided_for_type
    sso_attrs['provided_for_id'] = to.id
    sso_attrs['requested_completion_date'] =  Time.now 
    sso_attrs
  end

  def invoice_print_formats
    @invoice_print_formats ||= TemplateHelper.template_format_names(print_template, [customer_id, vendor_id].compact, select_option = false)
  end

  def self.gta_special_legal_classes
    return ['HUF','INDIVIDUAL']
  end

  def can_add_lrs_to_invoice?
    return true  if self.maker == Invoice::MAKER_MANUAL
    return false if to_pay? || prepaid? || billing_cycle_code.to_s.split("_").first == "single"
    return true
  end

  def credit_note?
    (invoice_type == INVOICE_TYPE_NEGATIVE_NOTE && vendor_id == shipx_customer_id) ||
      (invoice_type == INVOICE_TYPE_POSITIVE_NOTE && customer_id == shipx_customer_id)
  end

  def debit_note?
    (invoice_type == INVOICE_TYPE_NEGATIVE_NOTE && customer_id == shipx_customer_id) ||
      (invoice_type == INVOICE_TYPE_POSITIVE_NOTE && vendor_id == shipx_customer_id)
  end

  private

  def strip_whitespace_number
    self.number = self.number.strip
  end

  def digital_signature_adapter
    @digital_signature_adapter ||= shipx_customer&.digital_signature_adapter_impl.new(shipx_customer) if shipx_customer&.digital_signature_adapter_impl.present?
  end
  
  def xml_and_companies_for_invoice_print(current_company_id, include_pod_zip_in_email=false)
    self.generate_e_invoice_qrcode if self.e_invoice_code.present?
    self.save!
    self.reload
    if current_company_id == shipper_id
      print_xml = vendor_print_xml(include_pod_zip_in_email)
      companies = [vendor_id, shipper_id].compact.uniq
    else
      print_xml = customer_print_xml(include_pod_zip_in_email)
      companies = [shipper_id, vendor_id].compact.uniq
    end
    [print_xml, companies]
  end

  def set_defaults
    self.status = IN_PROGRESS if self.status.blank?
    #self.number = self.vendor.try(:next_invoice_reference) if self.number.blank?
    # #-- Iam not sure if this is needed here. Added for CreditDebitNote, not sure about other invoice types. 
    # self.number = next_vendor_notes_number if Invoice::INVOICE_CREDIT_DEBIT_TYPES.include?(self.invoice_type) && self.number.blank? && self.vendor_id == self.shipx_customer_id
    # self.customer_ref_number = next_customer_notes_number if Invoice::INVOICE_CREDIT_DEBIT_TYPES.include?(self.invoice_type) && self.customer_ref_number.blank? && self.shipper_id == self.shipx_customer_id    
  end

  def set_references
    generate_invoice_number = self.status == SUBMITTED || !TranstechHelper.operational_parameter_for(self.shipx_customer_id, :generate_invoice_no_only_on_submit)
    if self.invoice_type.nil? || self.invoice_type == INVOICE_TYPE_STANDARD
      self.number = next_number if self.number.blank? && self.vendor_id == self.shipx_customer_id  && generate_invoice_number
      self.customer_ref_number = next_customer_ref if self.customer_ref_number.blank? && self.shipper_id == self.shipx_customer_id
    else
      self.number = next_vendor_notes_number if self.number.blank? && self.vendor_id == self.shipx_customer_id  && generate_invoice_number
      self.customer_ref_number = next_customer_notes_number if self.customer_ref_number.blank? && self.shipper_id == self.shipx_customer_id    
    end
  end

  def next_number
    return nil if vendor.blank?
    _number = vendor.next_invoice_reference(vendor_address)
    self.number_generated = true if _number.present?
    _number
  end

  def next_customer_ref
    return nil if shipper.blank?
    _ref = shipper.next_vendor_invoice_reference(customer_address)
    self.customer_ref_generated = true if _ref.present?
    _ref
  end

  def next_vendor_notes_number
    return nil if vendor.blank?
    _number = vendor.next_customer_note(vendor_address)
    self.number_generated = true if _number.present?
    _number
  end

  def next_customer_notes_number
    return nil if shipper.blank?
    _ref = shipper.next_vendor_note(customer_address)
    self.customer_ref_generated = true if _ref.present?
    _ref
  end


  def equivalent_invoice_reference_uniqueness
    if number.present? && vendor_id.present? 
      query = Invoice.where(vendor_id: self.vendor_id, number: self.number)
      query = query.where('id <> ?', self.id) if self.id.present?
      query = query.reject(&:canceled?)
      errors.add :number, "^Duplicate invoice number" if query.count > 0
    end
  end

  def credit_debit_service_and_reasoncode
    return if is_credit_or_debit_note_against_invoice?
    return unless provided_service.present? || credit_or_debit_reasoncode.present? 

    if provided_service&.service&.service_category.name == "Generic Supplementary" && is_transport_order_required_for_credit_or_debit_note?
       errors.add :credit_or_debit_reasoncode, "^Service and Reasoncode is not matching"
    elsif provided_service&.service&.service_category.name != "Generic Supplementary" && !is_transport_order_required_for_credit_or_debit_note?
       errors.add :credit_or_debit_reasoncode, "^Service and Reasoncode is not matching"
    end
  end

  def check_reference_uniqueness
    if self.number_changed? && number.present? && vendor_id.present? && (number_generated.present? || shipper.shipx_customer?)
      query = Invoice.where(vendor_id: self.vendor_id, number: self.number)
      query = query.where('id <> ?', self.id) if self.id.present?
      query = query.reject(&:canceled?)
      errors.add :number, "^Duplicate invoice number" if query.count > 0
    end

    if self.customer_ref_number_changed? && customer_ref_number.present? && shipper_id.present? && customer_ref_generated.present?
      query = Invoice.where(shipper_id: self.shipper_id, customer_ref_number: self.customer_ref_number)
      query = query.where('id <> ?', self.id) if self.id.present?
      errors.add :customer_ref_number, "^Duplicate customer reference number" if query.count > 0
    end
  end

  def extended_validation_on_submit
    ExtensionManager.call_extension(:validate_invoice_on_submit, participants, invoice: self)
  end

  def validate_hold_facility_on_submit
    errors.add(:base, "Facility on Hold.") if vendor_address.try(:is_commercial_hold?) ||  customer_address.try(:is_commercial_hold?)
  end

# disabling this for timebeing. Cause more issues than value
#  def valid_invoice_date?
#    #return true unless billing_cycle_code.present? && invoice_date.present?
#    #date_str = billing_cycle_code.split("_")[1]
#    #start_date = Date.parse(date_str) if date_str.present?
#    return true if invoice_date.blank?
#    last_submitted_invoice = Invoice.where(:customer_id => self.customer_id, :vendor_id => self.vendor_id, :status => 'submitted').order(:invoice_date).last
#    last_submitted_invoice_date = last_submitted_invoice.try(:invoice_date).try(:to_date)
#    errors.add(:base, "Invoice date should be greater than invoice date of the submitted invoice") if last_submitted_invoice_date.present? && invoice_date.to_date < last_submitted_invoice_date
#  end

  def detail_api_xml(type=:customer, request_url)
    _invoice_methods = [:id, :number, :customer_ref_number, :invoice_date, :vendor_code, :vendor_name, :vendor_address_line1, :vendor_address_line2,
                        :vendor_city_name,:vendor_city, :vendor_state, :vendor_pin, :customer_name, :shipper_name, :customer_address_line1, :customer_address_line2,
                        :customer_city_name,:customer_city, :customer_state, :customer_pin, :customer_gst_number, :vendor_gst_number, :due_date,
                        :customer_facility_description, :vendor_facility_description,
                        :additional_notes_1, :cgst_percentage, :sgst_percentage, :igst_percentage, :utgst_percentage,
                        :total_charge, :other_charge, :contract_service_name,:contract_service_code, :contract_service_description, :contract_service_option,
                        :invoice_service_name,  :invoice_service_code, :invoice_service_description,
                        :shipper_company_id, :shipper_company_code,
                        :customer_company_id, :customer_company_code, :bill_to_facility_id, :bill_to_facility_code, :bill_from_facility_name, :bill_to_facility_name, :billing_dates,
                        :customer_facility_gst_no, :customer_pan_number, :vendor_company_id, :vendor_company_code, :vendor_facility_id, :vendor_facility_code,
                        :vendor_facility_gst_no, :vendor_pan_number, :invoice_group, :contract_name, :cost_center, :profit_center, :business_area,
                        :customer_accounting_category, :vendor_accounting_category, :submitted_date, :submission_notes,
                        :e_invoice_number, :e_invoice_code, :e_invoice_status, :e_invoice_cancel_expire_date, :e_invoice_cancel_reason, :e_invoice_cancel_remark, :is_shipx_generated_invoice
                        ]
    _transport_order_methods = [:id, :consignor_city, :consignee_city, :transport_order_reference,
                                :supplementary_service_provided_for_id, :supplementary_service_provided_for_type,
                                :supplementary_service_provided_for_number, :dispatch_date, :delivered_at, :total_charges, :reference_number, :transaction_date
                               ]

    _to_charge_notes = Proc.new do |op, cli|
      _hash = Hash.new
      _hash[cli.description] = _hash[cli.description].to_f + cli.total_charge.to_f;
      _hash.each do |k,v|
        op[:builder].tag!(k.gsub(/[ ,_]/, '-'), v)
      end
      transport_order_level_xml_for_invoice(op[:builder], cli)
      #to_xml(skip_instruct: true, only: {})
      end

    _to_charges = Proc.new do |op, rec|
       rec.charges.each do |k, v|
         op[:builder].tag!(k.gsub(/[ ,_]/, '-'), v)
       end

      rec.charges.each do |k, v|
        cli = rec.charge_line_items.select { |cl| cl.description == k }.last
        cli.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_to_charge_notes], root: 'charge')
      end
    end

    _additional_ref = Proc.new do |op, rec|
      invoice_additional_ref_xml(op[:builder], rec)
      #to_xml(skip_instruct: true, only: {})
    end

    _attachment_proc = Proc.new do |op, rec|
       op[:builder].tag!('document_url', request_url.present? ? URI.join(request_url, rec.document_url).to_s : rec.document_url )
    end

    _document_props = Hash.new.tap do |props|
      props[:only] = {}
      props[:methods] = _transport_order_methods
      props[:procs] = Proc.new do |op, rec|
        rec.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_to_charges], root: :charges)
      end
    end

    _proc = Proc.new do |op, rec|
      charges.values.to_xml(builder: op[:builder], skip_instruct: true, root: :charges)
      attachments.to_xml(builder: op[:builder], only:{}, methods: [:document_content_type, :document_type], procs: _attachment_proc, skip_instruct:true, root: :attachments)
      rec.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_additional_ref], root: 'additional_ref')
    end
    _children = { transport_orders:  _document_props }
    to_xml(skip_instruct: true,only:{}, methods: _invoice_methods, include: _children, procs:[_proc])
  end


  def transport_order_level_xml_for_invoice(xml, rec)
  return nil if ["cgst_tax","sgst_tax","igst_tax","utgst_tax"].include?(rec.description)
   if rec.try(:rating_rule).present?
      rating_rule = rec.rating_rule

      xml.tag!('units',rec.units)
      xml.tag!('rate',rec.unit_charge)
      xml.tag!('unit-measure',rec.unit_measure )
      xml.tag!('min-charges' ,rating_rule.try(:min_charges) )
      xml.tag!('minimum-units' ,rating_rule.try(:minimum_units).to_f )
      xml.tag!('fixed_charges' ,rating_rule.try(:fixed_charges) )
    else
      xml.tag!('units',rec.units)
      xml.tag!('rate',rec.unit_charge)
      xml.tag!('unit-measure',rec.unit_measure )
      xml.tag!('fixed_charges' ,rec.try(:fixed_charge).to_f )
    end
  end

  def vendor_payment_export_template
    return @vendor_payment_template if @vendor_payment_template
    @vendor_payment_template = TemplateHelper.template(SHIPX_EXPORT, CustomTemplate::VENDOR_PAYMENT_EXPORT, [vendor_id, customer_id, shipper_id].uniq, nil)
  end

  def customer_invoice_export_template
    return @customer_invoice_template if @customer_invoice_template
    @customer_invoice_template = TemplateHelper.template(SHIPX_EXPORT, CustomTemplate::CUSTOMER_INVOICE_EXPORT, [customer_id, shipper_id, vendor_id].uniq, nil)
  end

  def export_template(company=nil)
    vendor_payment?(company) ? vendor_payment_export_template : customer_invoice_export_template
  end

  def vendor_payment?(company=nil)
    company && [customer_id, shipper_id].include?(company.id)
  end

  def customer_invoice?(company=nil)
    company && company.id == vendor_id
  end

  def add_to_charges(charges_hash, description, amount, is_tax_line)
    charges_hash[description] ||= {:type => description, :display_name => ChargeHelperMethods.display_description(description), is_tax_line: is_tax_line.present?} 
    charges_hash[description][:amount] = charges_hash[description][:amount].to_f + amount
    if description  == "cgst_tax"
       charges_hash[description][:cgst_percentage] =  cgst_percentage
    elsif description == "sgst_tax"
       charges_hash[description][:sgst_percentage] =  sgst_percentage
    elsif description == "igst_tax"
      charges_hash[description][:igst_percentage]  =  igst_percentage
    elsif description == "utgst_tax"
      charges_hash[description][:utgst_percentage] =  utgst_percentage
    end
  end

  def add_invoice_charge_line_to_charges(charges_hash, charge_line)
    add_to_charges(charges_hash, charge_line.charge_type, charge_line.additional_charge, true) if charge_line.additional_charge > 0
    add_to_charges(charges_hash, charge_line.charge_type, charge_line.tax_amount, true) if RatingRule::TAXES.include?(charge_line.charge_type) && charge_line.tax_amount > 0
    add_to_charges(charges_hash, charge_line.cess1_name, charge_line.cess1_amount, true) if charge_line.cess1_name.present? && charge_line.cess1_amount > 0
    add_to_charges(charges_hash, charge_line.cess2_name, charge_line.cess2_amount, true) if charge_line.cess2_name.present? && charge_line.cess2_amount > 0
  end

  def create_invoice_lines
    Invoice.transaction do 
      minimum_charges.each do |m|
        current_charge = charges[m.charge_type].try(:[], :amount).to_f
        additional_charge = [0, m.minimum_charge.to_f - current_charge - m.fixed_charge.to_f].max + m.fixed_charge.to_f
        if additional_charge >= 0
          cl = self.invoice_charge_line_items.create!(:charge_type => m.charge_type,
                                                      :additional_charge => additional_charge
                                                     )
          add_invoice_charge_line_to_charges(charges, cl)
        end
      end
    end
  end

  def allowed_charge_types
    RatingRule.charge_types_for_tag(RatingRule::RATING_TAG_INVOICE, include_freight: true)
  end

  def auto_approval?(company)
    company.shipx_customer? if company.respond_to?(:shipx_customer?)
  end

  def has_valid_pin?
    return unless invoice_pincode.present?
    return unless new_record? || self.changes['invoice_pincode'].present? || self.changes['invoice_state'].present?
    errors.add(:base, "Invalid Pin") unless  TranstechHelper.valid_pin?(invoice_pincode, invoice_state, override=true)
  end

  def check_for_valid_gst_number?
    return if new_record? || is_equivalent_invoice?# let us not fail with generate invoice. It shoudl fail on submit invoice.
    if customer_gst_number_changed? && self.read_attribute(:customer_gst_number).present?
       errors.add(:base, "Invalid Customer GST Number.") unless  TranstechHelper.valid_gst_number?(self.read_attribute(:customer_gst_number))
    end
    if vendor_gst_number_changed? && self.read_attribute(:vendor_gst_number).present?
       errors.add(:base, "Invalid Vendor GST Number.")   unless TranstechHelper.valid_gst_number?(self.read_attribute(:vendor_gst_number))
    end
  end
  memoize :allowed_charge_types, :allowed_charge_types_list,  :transport_orders_with_charges
end

# == Schema Information
#
# Table name: invoices
#
#  id                           :integer          not null, primary key
#  number                       :string(40)
#  invoice_date                 :datetime
#  due_date                     :datetime
#  submitted_at                 :datetime
#  total_charge                 :decimal(12, 3)
#  status                       :string(64)
#  customer_id                  :integer
#  vendor_id                    :integer
#  creator_id                   :integer
#  updater_id                   :integer
#  created_at                   :datetime
#  updated_at                   :datetime
#  customer_facility_id         :integer
#  vendor_facility_id           :integer
#  billing_cycle_code           :string(255)
#  invoice_group                :string(255)
#  invoice_facility_group       :string(255)
#  maker                        :string(255)      default("auto")
#  invoice_addressline_1        :string(255)
#  invoice_addressline_2        :string(255)
#  invoice_addressline_3        :string(255)
#  invoice_city                 :string(50)
#  invoice_state                :string(50)
#  invoice_pincode              :string(8)
#  additional_notes_1           :string(255)
#  additional_notes_2           :string(255)
#  additional_notes_3           :string(255)
#  closing_notes                :text
#  publish_to_vendor            :boolean          default(FALSE)
#  publish_to_customer          :boolean          default(FALSE)
#  provided_service_option_id   :integer
#  print_group                  :string(255)
#  rejection_notes              :text
#  can_recompute_tax            :boolean          default(TRUE)
#  shipper_id                   :integer
#  pod_zip_in_progress          :boolean          default(FALSE)
#  customer_ref_number          :string(255)
#  is_generic_customer_invoice  :boolean
#  customer_gst_number          :string(255)
#  vendor_gst_number            :string(255)
#  company_name                 :string(255)
#  override_pso_id              :integer
#  tax_exempt                   :boolean
#  cost_center                  :string(255)
#  payment_terms                :string(255)
#  invoice_ref1                 :string(255)
#  invoice_ref2                 :string(255)
#  invoice_ref3                 :string(255)
#  revise_requested             :boolean          default(FALSE)
#  e_invoice_number             :string(255)
#  e_invoice_code               :text
#  e_invoice_status             :string(255)
#  e_invoice_cancel_expire_date :datetime
#  e_invoice_cancel_reason      :string(255)
#  e_invoice_cancel_remark      :string(255)
#  submission_notes             :text
#  is_shipx_generated_invoice   :boolean          default(TRUE)
#  credit_ledger_id             :integer
#  transport_order_contract_id  :integer
#  invoice_type                 :string(255)
#  credit_or_debit_reason_code  :integer
#  possible_recovery_option     :integer
#
# Indexes
#
#  index_invoices_on_customer_id  (customer_id)
#  index_invoices_on_shipper_id   (shipper_id)
#  index_invoices_on_vendor_id    (vendor_id)
#
