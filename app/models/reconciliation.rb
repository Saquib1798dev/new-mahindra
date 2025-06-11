class Reconciliation < ActiveRecord::Base

  include WithScopeConcern
	INITIAL    							= 'initial'
  IN_PROGRESS 						= 'in_progress'
  COMPLETED               = 'closed'
  DATE_TYPE_OPTIONS       = ['ready_for_pickup_at', 'dispatch_date']
  DASHBOARD_STATUS_ARRAY  = [INITIAL, IN_PROGRESS]

  belongs_to		:file_upload,  			:class_name => 'FileUpload', 			:foreign_key => :file_upload_id, :dependent  => :destroy
  belongs_to    :customer,     			:class_name => 'Company',    			:foreign_key => :customer_id
  belongs_to    :vendor,       			:class_name => 'Company',    			:foreign_key => :vendor_id
  # belongs_to    :creator,      			:class_name => 'User',    			  :foreign_key => :creator_id
  has_many      :reconcile_details, :class_name => 'ReconcileDetail', :foreign_key => :reconcile_id,  :dependent  => :destroy
  before_create :set_start_and_end_date
  after_create  :offline_process_data

  validates_presence_of :customer,   :vendor
  validates_presence_of :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |r| r.new_record? && (r.date_range_type == 'date_range')}
  validate 							:start_date_and_end_date_should_be_in_range, :if => Proc.new { |r| r.new_record? }
  accepts_nested_attributes_for :file_upload

  acts_as_xapian              :texts =>  [:file_name, :status, :vendor_name, :customer_name, :file_import_translation_name],
                              :terms => [[:vendor_id_to_s, 'S', 'sender'],
                                         [:customer_id_to_s, 'R', 'recipient']
                                        ]

  attr_accessor :date_range_type, :vendor_name, :notes

  [:vendor, :customer].each do |entity|
    define_method("#{entity}_name") { send(entity).try(:name) }
    define_method("#{entity}_code") { send(entity).try(:code) }
    define_method("#{entity}_id_to_s") { send(entity).try(:id).try(&:to_s) }
  end

  [INITIAL, IN_PROGRESS, COMPLETED].each do |status|
    define_method("#{status}?") { self.status == status}
  end

  ReconcileDetail::ALL_STATES.each do |state|
    define_method("#{state}_reconcile_details") { reconcile_details.where(state: state)}
  end

  def offline_process_data
    self.update_attributes(uploaded_row_size: file_upload.send(:document_file_row_size).to_i)
  	self.reconcile_details.map(&:destroy)
    if SidekiqWorker.is_worker_active?(ProcessReconciliationDataWorker)
      Rails.logger.info("Reconciliation---Reconciliation---ProcessReconciliationDataWorker---")
      ProcessReconciliationDataWorker.perform_async(self.id)
    else
      Rails.logger.info("Reconciliation---Reconciliation---DelayedJob---")
      self.send_later(:process_data)
    end
  end

  def process_data
  	file_upload.process_uploaded_file(true, creator, vendor_id, file_upload)
  	create_reconcile_details if criteria?
    auto_resolved_reconcile_details.map(&:resolve!)
    self.update_attributes({status: IN_PROGRESS})
  end

  def get_reconcilable_hash_by(number, reference_number=nil, import_reconcilable_type=nil)
    return {} if number.blank? && reference_number.blank?
    return get_service_order_reconciliable(number, reference_number) if ["serviceorder", "suppserviceorderbill"].include?(import_reconcilable_type&.downcase)
  	company_id = invoice_type == VENDOR ? customer_id : vendor_id
    tos = TransportOrder.where(number: number) if number.present?
    tos = TransportOrder.where(invoice_number: reference_number) if reference_number.present? && (number.blank? || (tos.blank? && number == reference_number))
    tos = tos.where("state not in (?)", [Lr::CANCELED]).where("shipper_id = ? or service_provider_id = ?", company_id, company_id)
  	tos = get_vendor_reconcilable_for(tos) if tos.present? && invoice_type == VENDOR
  	tos = get_customer_reconcilable_for(tos) if tos.present? && invoice_type == CUSTOMER
  	tos.size == 1 ? tos.first : tos.size == 0 ? get_manifest_reconcilable_by(number, reference_number) : nil
  end

  def get_service_order_reconciliable(number, reference_number)
    sos = SupplementaryServiceOrder.where(id: number.gsub(/^SSO/, '')) if number.present? && number.starts_with?('SSO')
    sos = SupplementaryServiceOrder.where(number: number) if number.present? && !number.starts_with?('SSO')
    sos = SupplementaryServiceOrder.where(customer_reference: reference_number) if reference_number.present? && invoice_type == CUSTOMER && (number.blank? || (sos.blank? && number == reference_number))
    sos = SupplementaryServiceOrder.where(vendor_reference: reference_number) if reference_number.present? && invoice_type == VENDOR && (number.blank? || (sos.blank? && number == reference_number))
    sos = sos.where("status not in (?)", [SupplementaryServiceOrder::STATUS_CANCELED])
    sos = invoice_type == CUSTOMER ? sos.where(customer_id: customer_id) : sos.where(service_provider_id: vendor_id)
    # TODO:  Need to add extra clause for service_order.company_id
    return nil unless sos.size == 1
    so = sos.first
    sob = invoice_type == CUSTOMER ? so&.customer_supplementary_service_order_bill : so&.vendor_supplementary_service_order_bill
    return sob.present? ? {act_rec: sob, add_on: false} : nil
  end

  def process_reconcile_details(attrs={}, reconcilable_hash={})
    return nil if !can_process_reconcile_detail?(reconcilable_hash)
    attrs = get_attrs_with_reconcilable(attrs, reconcilable_hash)
    recompute = attrs.delete(:recompute_charges)
    additional_ref_attributes = attrs.delete(:additional_ref_attributes)
    attrs, reconcile_detail = get_reconcile_detail_for_add_on(attrs) if reconcilable_hash[:add_on].present?
    attrs, reconcile_detail = get_reconcile_detail_and_state(attrs) unless reconcile_detail.present?
    if recompute && (reconcilable_hash[:add_on].blank? || reconcile_detail.blank?)
      reconcilable_hash[:act_rec].compute_rate_and_save if reconcilable_hash[:act_rec].respond_to?(:compute_rate_and_save)
    end
  	rd = create_or_update_reconcile_detail!(attrs, reconcile_detail)
  	rd.save if rd.respond_to?(:id) && rd.valid? && rd.id.blank?
    create_additional_ref(rd, additional_ref_attributes) if additional_ref_attributes.present? && rd.present? && rd.reconcilable_id.present?
  end

  def create_additional_ref(rec_de, attrs)
     data = attrs[:data]
     additional_ref = rec_de.additional_ref
     additional_ref = rec_de.build_additional_ref_for_company unless additional_ref.present?
     additional_ref.data = data
     if !additional_ref.save
        raise APIError.new(message: additional_ref.errors.full_messages.map(&:inspect).join(', '), status: APIError::RecordInvalid)
     end
  end

  def can_process_reconcile_detail?(reconcilable_hash)
    reconcile_detail = reconcile_details.find_by_reconcilable_id(reconcilable_hash[:act_rec].try(:id))
    return true if reconcilable_hash.blank? || reconcile_detail.blank? || reconcilable_hash[:add_on].present?
    reconcile_detail.is_closed?
  end

  def create_or_update_reconcile_detail!(attrs, reconcile_detail=nil)
  	ReconcileDetail.transaction do
  		reconcile_detail.present? ? reconcile_detail.update_attributes(attrs) : self.reconcile_details.create(attrs)
  	end
  end

  def close!(attrs)
    return false if closed?
    Reconciliation.transaction do
      notes = attrs[:notes]
      self.update_attributes({status: COMPLETED, notes: notes})
      pending_reconcile_details.map{|rd| rd.update_attributes!({state: ReconcileDetail::ERROR, notes: notes, is_closed: true})}
    end
  end

  def is_pending?
    pending_reconcile_details.present?
  end

  def pending_reconcile_details
    reconcile_details.where(state: [ReconcileDetail::PENDING, ReconcileDetail::IN_PROGRESS])
  end

  def recomputable_reconcile_details
    reconcile_details.where(state: ReconcileDetail::PENDING)
  end

  def file_name
    return @file_name if @file_name.present?
    @file_name = file_upload.document_file_name.chomp('.done').split('.')[0..-2].join(' ').gsub(/_/, ' ')
  end

  def file_import_translation
    import_translation = ImportTranslationHeader.find_by_id file_upload.try(:import_translation_header_id)
  end

  def file_import_translation_name
    file_import_translation.try(:template_name)
  end

  def file_row_size
    return @file_row_size if @file_row_size
    #removing heading row
    @file_row_size = uploaded_row_size.to_i < 1 ? 0 : (uploaded_row_size - 1) 
  end

  def error_file
    return @error_file if @error_file.present?
    @error_file = file_upload.get_error_file_name(file_upload)
  end

  def group_by_count
    return @group_by_count if @group_by_count.present?
    @group_by_count = reconcile_details.group('state').count
    @group_by_count['eligible_count'] = reconcile_details.where("state not in (?)", [ReconcileDetail::MISSING_IN_FILE]).count
    @group_by_count
  end

  def criteria?
    start_date.present? && end_date.present? && date_type.present?
  end

  def can_recompute?
    recomputable_reconcile_details.detect{|rd| !rd.can_recompute?}.blank?
  end

  def offline_recompute
    return false unless can_recompute?
    recomputable_reconcile_details.update_all({can_recompute: false})
    # self.send_later(:recompute!)
    if SidekiqWorker.is_worker_active?(ReconciliationRecomputeWorker)
      Rails.logger.info("Reconciliation---offline_recompute---ReconciliationRecomputeWorker---")
      ReconciliationRecomputeWorker.set(queue: 'default_recompute').perform_async(self.id)
    else
      Rails.logger.info("Reconciliation---offline_recompute---DelayedJob---")
      self.send_later_with_options({queue: 'default_recompute'}, :recompute!)
    end
  end

  def recompute!
    recomputable_reconcile_details.where(can_recompute: false).each do |rd|
      Rails.logger.info("reconciliation for #{id} #{rd.id}")
      begin
        ReconcileDetail.transaction(requires_new: true) do
          rd.reconcilable.try(:compute_rate_and_save)
          rd.can_recompute = true
          rd.set_state_and_reason
          rd.save!
        end
      rescue => e
        Rails.logger.warn("reconciliation failed for #{id} #{rd.id}")
      end
    end
  end

  def find_duplicate_reconcile_details_for(transport_order, can_update=false)
    return nil if transport_order.blank?
    reconcile_detail = reconcile_details.where(reconcilable_id: transport_order.try(:id), add_on: false).last
    if reconcile_detail.present?
      attrs = {is_closed: true, state: ReconcileDetail::ERROR, reconcilable_id: nil, reconcilable_type: nil, reason: "Duplicate Record"}
      reconcile_detail.update_attributes(attrs)
    end
  end

  def reprocessable_reconcile_details
    reconcile_details.where(state: ReconcileDetail::ERROR).select { |rec_de| ["No record found", "FOCs are not reconciliable"].include?(rec_de.reason) || reprocessable_sso?(rec_de) }
  end

  def reprocessable_sso?(rec_de)
    return false unless rec_de.reconcilable.is_a?(SuppServiceOrderBill) && rec_de.reason == "Record is not in reconciliable state"
     (rec_de&.reconcilable&.created?) ||
    (rec_de&.reconcilable&.delivered?) || rec_de&.reconcilable&.automatic_charge_computation_required? || rec_de&.reconcilable&.edit_charge?
  end

  def total_errored_reconcile_details
    reconcile_details.where(state: ReconcileDetail::ERROR)
  end

  def reprocessable_count
    reprocessable_reconcile_details.count
  end

  def none_reprocessable_count
     total_errored_reconcile_details.count - reprocessable_reconcile_details.count
  end

  def reprocess_errored_data
    return unless reprocessable_reconcile_details.present?
    if SidekiqWorker.is_worker_active?(ReprocessReconciliationDataWorker)
      Rails.logger.info("Reconciliation---reprocess_errored_data---ReprocessReconciliationDataWorker---")
      ReprocessReconciliationDataWorker.perform_async(self.id)
    else
      Rails.logger.info("Reconciliation---reprocess_errored_data---DelayedJob---")
      self.send_later(:reprocess_data)
    end
  end

  def reprocess_data
    reprocessable_reconcile_details.each do |rec_de|
    attrs = {}
    attrs[:reconcilable_number] = rec_de&.reconcilable_number
    attrs[:reference_number]    = rec_de&.reference_number
    attrs[:reconcilable_type]   = rec_de&.reconcilable_type
    attrs[:rec_de_id]           = rec_de&.id
    reprocess_for_reconcile_details(get_reconcilable(attrs[:reconcilable_number], attrs[:reference_number], attrs[:reconcilable_type]),attrs)
   end
  end

   def get_reconcilable(number, reference_number, reconcilable_type)
    self.get_reconcilable_hash_by(number, reference_number, reconcilable_type)
  end

  def reprocess_for_reconcile_details(reconcilable_hash, attrs)
    if reconcilable_hash.blank?
      self.process_reconcile_details(attrs)
    else
      self.find_duplicate_reconcile_details_for(reconcilable_hash[:act_rec], true)
      self.process_reconcile_details(attrs, reconcilable_hash)
    end
  end

  private

  def get_vendor_reconcilable_for(transport_orders)
  	actual_tos = transport_orders.map{|_to| get_actual_vendor_reconcilable(_to) }.flatten.uniq.compact.select{|k| k[:act_rec].present?}
   	actual_tos = actual_tos.select{|h| h[:act_rec].try(:service_provider_id) == vendor_id}
    return actual_tos if actual_tos.size <= 1
    actual_tos = actual_tos.select{|h| h[:act_rec].try(:automatic_charge_computation_required?) && h[:act_rec].try(:edit_charge?)}
  	actual_tos.size == 1 ? actual_tos : []
  end

  def get_actual_vendor_reconcilable(transport_order)
  	return {} if transport_order.blank?
  	tos = []
  	tos << transport_order if transport_order.shipper_id == customer_id
  	tos << transport_order.secondary_transport_order if transport_order.service_provider_id == customer_id && transport_order.respond_to?(:secondary_transport_order)
  	tos.compact.uniq.map{|to| {act_rec: to, add_on: false}} + get_add_on_vendor_reconcilable(transport_order)
  end

  def get_add_on_vendor_reconcilable(transport_order)
  	return [] if transport_order.blank? || !transport_order.is_a?(Lr)
  	challan = transport_order.manifests.select(&:delivery?).last.try(:challan)
  	challan.present? && challan.shipper_id == customer_id ? [{act_rec: challan, add_on: true}] : []
  end

  def get_customer_reconcilable_for(transport_orders)
    actual_tos = transport_orders.map{|_to| get_actual_customer_reconcilable(_to) }.flatten.uniq.compact.select{|k| k[:act_rec].present?}
    actual_tos = actual_tos.select{|h| h[:act_rec].try(:shipper_id) == customer_id }
    return actual_tos if actual_tos.size <= 1
    actual_tos = actual_tos.select{|h| h[:act_rec].try(:automatic_charge_computation_required?) && h[:act_rec].try(:edit_charge?)}
    actual_tos.size == 1 ? actual_tos : []
  end

  def get_actual_customer_reconcilable(transport_order)
    return {} if transport_order.blank?
    tos = []
    tos << transport_order if transport_order.service_provider_id == vendor_id
    tos << transport_order.master_lr if transport_order.shipper_id == vendor_id
    tos.compact.uniq.map{|to| {act_rec: to, add_on: false}} + get_add_on_customer_reconcilable(transport_order)
  end

  def get_add_on_customer_reconcilable(transport_order)
    return [] if transport_order.blank? || transport_order.automatic_charge_computation_required? || !transport_order.is_a?(Lr)
    trip_order = transport_order.manifests.select(&:trip_order).last.try(:trip_order)
    trip_order.present? ? [{act_rec: trip_order, add_on: true}] : []
  end

  def get_attrs_with_reconcilable(attrs, reconcilable_hash)
    return attrs if reconcilable_hash.blank?
    to = reconcilable_hash[:act_rec]
    attrs = attrs.merge({reconcilable_id: to.id, reconcilable_number: to.number, reconcilable_type: to.type, add_on: reconcilable_hash[:add_on]})
    attrs
  end

  def get_reconcile_detail_for_add_on(attrs)
    reconcile_detail = reconcile_details.where(add_on: true, reconcilable_id: attrs[:reconcilable_id]).last
    return attrs, nil if reconcile_detail.blank?
    charge_array = [ActiveSupport::JSON.decode(attrs[:charge_attrs]), reconcile_detail.charges_hash].compact
    charge_attrs = charge_array.inject{|memo, el| memo.merge( el ){|k, old_v, new_v| old_v.to_f + new_v.to_f}}
    attrs = attrs.merge({charge_attrs: ActiveSupport::JSON.encode(charge_attrs), total_charge: charge_attrs.values.map(&:to_f).sum, state: nil})
    return attrs, reconcile_detail
  end

  def get_reconcile_detail_and_state(attrs)
    return unless attrs.present?
    rec_de_id = attrs.delete(:rec_de_id)
    rec_de    = reconcile_details.where(id: rec_de_id).last
    attrs = attrs.merge(state: nil, reason: nil) if rec_de.present? && rec_de.reconcilable_id.blank? && attrs[:reconcilable_id].present?
    return attrs, rec_de
  end

  def get_manifest_reconcilable_by(number, reference_number=nil)
    return {} if number.blank? && reference_number.blank?
    company_id = invoice_type == VENDOR ? customer_id : vendor_id
    manifests = Manifest.where(service_provider_id: company_id)
    ms = manifests.where(number: number) if number.present?
    ms = manifests.where(reference_number: reference_number) if reference_number.present? && (number.blank? || (ms.blank? && number == reference_number))
    ms = ms.select{|m| m.challan.present? && !m.challan.canceled? } if invoice_type == VENDOR
    ms = ms.select{|m| m.trip_order.present? && !m.trip_order.canceled? } if invoice_type == CUSTOMER
    return nil if ms.size != 1
    get_actual_manifest_reconcilable(ms.last)   
  end

  def get_actual_manifest_reconcilable(manifest)
    _to = manifest.challan if invoice_type == VENDOR && manifest.challan.service_provider_id == vendor_id 
    _to = manifest.trip_order if invoice_type == CUSTOMER && manifest.trip_order.try(:shipper_id) == customer_id 
    _to.try(:automatic_charge_computation_required?) && _to.edit_charge? ? {act_rec: _to, add_on: false} : nil
  end

  def create_reconcile_details
  	return nil unless criteria?
  	type = [Lr.to_s]
    type << (invoice_type == VENDOR ? Challan.to_s : TripOrder.to_s)
    tos = TransportOrder.where(shipper_id: customer_id, service_provider_id: vendor_id)
    tos = tos.where("((type in (?) AND state not in (?) AND #{date_type} BETWEEN ? AND ? ) OR (type = ? AND state = ? AND created_at BETWEEN ? AND ?))", type, [Lr::CANCELED],
                    start_date, end_date, SuppServiceOrderBill.to_s, TransportOrder::DELIVERED , start_date, end_date)
  	tos = tos.where("id not in (?)", reconcile_details.map(&:reconcilable_id).compact) if reconcile_details.detect(&:reconcilable_id).present?
  	tos = tos.where("not exists (select '1' from transport_order_extensions where compute_charges = false and transport_order_extensions.transport_order_id = transport_orders.id)")
  	tos = tos.select(['id', 'type', 'number', 'provided_service_option_id', 'invoice_id', 'extn_attrs']).preload([:provided_service, {:secondary_transport_orders => :provided_service}]).all
		tos.each {|to|	process_reconcile_details({state: ReconcileDetail::MISSING_IN_FILE}, {act_rec: to, add_on: false}) if to.edit_charge? }
  end

  def start_date_and_end_date_should_be_in_range
    return errors.add(:base, "Please select Date and Date Type") if (date_range_type.present? ^ date_type.present?)
    return errors.add(:base, "Please Select only Past Date") if end_date.present? && end_date.try(:to_date) > Date.today
  	return true if date_range_type.blank?
    if date_range_type == 'date_range'
      begin
        valid_start_date = start_date.to_date
        valid_end_date   = end_date.to_date
      rescue => exception
        errors.add(:base, "Invalid date format. Please select date from calendar")
        return
      end
    end

    if end_date.present? && start_date.present? && date_range_type == 'date_range'
      errors.add(:base, "Start date and End date should not have a difference of more than 31 days") if (end_date.to_date - start_date.to_date).to_i > REPORT_DATE_RANGE
    end
  end

  def set_start_and_end_date  	
  	return nil if date_range_type.blank?
  	self.start_date, self.end_date = ReportRecord.send(:get_date_range, date_range_type, self.start_date.to_s, self.end_date.to_s)
  end
end

# == Schema Information
#
# Table name: reconciliations
#
#  id                :integer          not null, primary key
#  file_upload_id    :integer
#  customer_id       :integer
#  vendor_id         :integer
#  status            :string(15)
#  invoice_type      :string(15)
#  reference_number  :string(50)
#  date_type         :string(50)
#  start_date        :datetime
#  end_date          :datetime
#  uploaded_row_size :integer
#  creator_id        :integer
#  updater_id        :integer
#  created_at        :datetime
#  updated_at        :datetime
#  notes             :string(255)
#  reason            :string(255)
#
