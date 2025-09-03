class EwayApi < ActiveRecord::Base
  INTEGRATION_TYPE_EWAY              = 'eway'

  STATE_PROCESSED               = "processed"
  STATE_UNPROCESSED             = "unprocessed"
  STATE_ERROR                   = "error"
  STATE_DO_NOT_PROCESS          = "do_not_process"

  EWAY_NOT_REQ                  = "not_required"
  EWAY_REQ_VERIFICATION_PENDING = "required_verification_pending"
  EWAY_REQ_VALIDATION_ERROR     = "required_validation_error"
  EWAY_REQ_VERIFIED             = "required_verified"
  EWAY_CLOSED                   = "closed"
  EWAY_VALID_STATUSES           = [EWAY_NOT_REQ, EWAY_REQ_VERIFICATION_PENDING, EWAY_REQ_VALIDATION_ERROR, EWAY_REQ_VERIFIED, EWAY_CLOSED]

  API_TYPE_VALIDATE             = "validate"
  API_TYPE_PART_A               = "part_a"
  API_TYPE_PART_B               = "part_b"
  API_TYPE_EXTEND_VALIDITY      = "extension"
  API_TYPE_CONSOLIDATION        = 'consolidation'
  API_TYPE_UPDATE_LOCATION      = "update_location"
  API_TYPE_UPDATE_TRANSPORTER   = "update_transporter"

  EWAY_NONE                     = "None"
  EWAY_PART_A                   = "Part A"
  EWAY_PART_B                   = "Part B"
  EWAY_PART_AB                  = "Part A & B"
  EWAY_BILL_PROCESS             = [EWAY_NONE, EWAY_PART_A, EWAY_PART_B, EWAY_PART_AB]

  CONSOLIDATION_NOT_REQ         = "consolidation_not_required"
  CONSOLIDATION_PENDING         = "consolidation_pending"
  CONSOLIDATION_SUCCESS         = "consolidation_success"
  CONSOLIDATION_FAILURE         = "consolidation_failed"
  CONSOLIDATION_VALID_STATUS    = [CONSOLIDATION_NOT_REQ, CONSOLIDATION_PENDING, CONSOLIDATION_SUCCESS, CONSOLIDATION_FAILURE]

  belongs_to   :lr
  belongs_to   :sub_manifest

  validate     :presence_of_requestable_id

  after_create :trigger_eway_api_offline

  def self.validation_pending?(eway_status)
    eway_status.present? && [EWAY_REQ_VERIFICATION_PENDING, EWAY_REQ_VALIDATION_ERROR].include?(eway_status)
  end

  def self.verified?(eway_status)
    eway_status.present? && [EWAY_REQ_VERIFIED].include?(eway_status)
  end

  def self.errored?(eway_status)
    eway_status.present? && [EWAY_REQ_VALIDATION_ERROR].include?(eway_status)
  end

  def self.valid_status?(eway_status)
    eway_status.present? && EWAY_VALID_STATUSES.include?(eway_status)
  end

  def self.valid_consolidated_status?(consolidated_status)
    consolidated_status.present? && CONSOLIDATION_VALID_STATUS.include?(consolidated_status)
  end

  def self.valid_process_requirement?(process_type)
    process_type.present? && EWAY_BILL_PROCESS.include?(process_type)
  end

  def self.eway_process_required?(process_type)
    process_type.present? && process_type != EWAY_NONE
  end

  def self.get_last_known_location_for(requestable)
    requestable.eway_apis.select{|e| e.processed? }.sort_by(&:id).last.try(:last_known_location)
  end

  def self.company_eligible_for_part_b_process?(process_type)
    process_type.present? && [EWAY_PART_B, EWAY_PART_AB].include?(process_type)
  end

  def is_change_location_required?
    eway_impl_klass.respond_to?(:can_location_changed_for?) && eway_impl_klass.can_location_changed_for?(eway_req_company.try(:id))
  end


  def is_validation_call?
    api_process_type == API_TYPE_VALIDATE
  end

  def is_part_b_call?
    api_process_type == API_TYPE_PART_B
  end

  def is_part_a_call?
    api_process_type == API_TYPE_PART_A
  end

  def is_consolidation_process?
    api_process_type == API_TYPE_CONSOLIDATION
  end

  def is_update_location?
    api_process_type == API_TYPE_UPDATE_LOCATION
  end

  def is_ownership_transfer_call?
    api_process_type == API_TYPE_UPDATE_TRANSPORTER
  end

  def processed?
    api_state == STATE_PROCESSED
  end

  def do_not_process?
    api_state == STATE_DO_NOT_PROCESS
  end

  def mark_as_do_not_process
    self.update_attributes!(api_state: STATE_DO_NOT_PROCESS)
  end

  def eway_impl_klass
    @eway_impl_klass ||= eway_req_company.try(:eway_bill_integration_impl)
  end

  def eway_req_company
    _company = eway_requestable.is_a?(Lr) ? eway_requestable.shipx_customer : eway_requestable.manifest.try(:service_provider)
    (_company.present? && _company.shipx_customer?) ? _company : nil
  end

  def trigger_eway_api_offline
    if SidekiqWorker.is_worker_active?(TriggerEwayApiWorker)
      Rails.logger.info("EwayApi---trigger_eway_api_offline---TriggerEwayApiWorker---")
      TriggerEwayApiWorker.perform_in(20.seconds, self.id)
    else
      Rails.logger.info("EwayApi---trigger_eway_api_offline---DelayedJob---")
      self.send_later(:trigger_eway_api)
    end
  end

  def eway_requestable
    @eway_requestable ||= lr_id.present? ? lr : sub_manifest
  end

  def eway_participants
    eway_requestable.is_a?(Lr) ? eway_requestable.participants : eway_requestable.manifest.participants
  end

  def is_blank_eway_bill_number?
    eway_requestable.is_a?(Lr) && self.eway_bill_number.blank?
  end

  def change_ewb_location
    if is_change_location_required?
      eway_impl_klass.new.update_location(self)
    else
      self.update_attributes!(api_state: STATE_DO_NOT_PROCESS, response: "YML VALIDATION: #{eway_impl_klass} - UpdateTransporter URL not found - for #{eway_req_company.try(:id)}")
      nil
    end
  end

  def trigger_eway_api
    return if do_not_process? || processed?

    handling_blank_eway_number if is_blank_eway_bill_number?
    return if is_blank_eway_bill_number?

    if eway_impl_klass.blank?
      self.update_attributes!(api_state: STATE_ERROR, response: "Error: Eway Integration Class not found")
    else
      if eway_requestable.closed? || ( eway_requestable.is_a?(Lr) && consignment_invoices.blank? )
        self.update_attributes!(api_state: STATE_DO_NOT_PROCESS, response: "Lr/Trip has been closed")
      else
        response = case api_process_type
                   when API_TYPE_VALIDATE           then eway_impl_klass.new.respond_to?(:validate) && eway_impl_klass.new.validate(self)
                   when API_TYPE_PART_A             then eway_impl_klass.new.respond_to?(:register_part_a) && eway_impl_klass.new.register_part_a(self)
                   when API_TYPE_PART_B             then eway_impl_klass.new.respond_to?(:register_part_b) && eway_impl_klass.new.register_part_b(self)
                   when API_TYPE_EXTEND_VALIDITY    then eway_impl_klass.new.respond_to?(:extend_validity) && eway_impl_klass.new.extend_validity(self)
                   when API_TYPE_CONSOLIDATION      then eway_impl_klass.new.respond_to?(:consolidate_eway_bills) && eway_impl_klass.new.consolidate_eway_bills(self)
                   when API_TYPE_UPDATE_TRANSPORTER then eway_impl_klass.new.respond_to?(:update_transporter) && eway_impl_klass.new.update_transporter(self)
                   when API_TYPE_UPDATE_LOCATION    then change_ewb_location
                   end
        process_api_response(response)
      end
    end
  end

  def process_api_response(res_obj)
    return unless res_obj.present?
    if eway_impl_klass.respond_to?(:asynchronous_response?) && eway_impl_klass.asynchronous_response?(api_process_type)
      if SidekiqWorker.is_worker_active?(GetSynchronousResponseWorker)
        Rails.logger.info("EwayApi---process_api_response---GetSynchronousResponseWorker---")
        payload = serialize_for_sidekiq(res_obj) 
        GetSynchronousResponseWorker.perform_in(1.minute, self.id, payload)
      else
        Rails.logger.info("EwayApi---process_api_response---DelayedJob---")
        self.send_later_at(1.minute.since, :get_synchronous_response, res_obj)
      end
    else
      update_eway_response(res_obj)
    end
  end


  def serialize_for_sidekiq(obj)
    case obj
    when OpenStruct                     then serialize_for_sidekiq(obj.to_h)
    when Hash                           then obj.transform_values { |v| serialize_for_sidekiq(v) }
    when Array                          then obj.map { |v| serialize_for_sidekiq(v) }
    when Time, Date, DateTime           then obj.iso8601
    when String, Numeric, TrueClass, FalseClass, NilClass
      obj
    else
      obj.respond_to?(:as_json) ? obj.as_json : obj.to_s
    end
  end

  def get_synchronous_response(response_received)
    return if eway_requestable.closed?
    _response = eway_impl_klass.new.get_synchronous_response(self, response_received)
    update_eway_response(_response)
  end

  def update_eway_response(res_obj)
    return unless res_obj.present?
    _response = res_obj.response
    _status   = consignment_invoices.last.try(:eway_bill_status) if eway_requestable.is_a?(Lr)

    if !res_obj.is_success
      _status = EWAY_REQ_VALIDATION_ERROR
    else
      _status = EWAY_REQ_VERIFIED
      ewb_owner_id, ewb_owner_name = get_transporter_details(res_obj.transporter_gstno, res_obj.transporter_name) if is_validation_call? && ( res_obj.transporter_gstno.present? || res_obj.transporter_name.present? )
    end

    _response          = res_obj.response

    # Extension will validate the EWB values and return an array [error message, attrs to be updated ]
    _msg, _ci_updatable_attrs = ExtensionManager.call_extension(:validate_ewb_data, eway_participants, eway_api: self, response: res_obj, ewb_owner_id: ewb_owner_id)&.flatten if res_obj.is_success && is_validation_call?

    _status = EWAY_REQ_VALIDATION_ERROR if _msg.present?
    put_on_eway_verification_hold(_msg) if _status == EWAY_REQ_VALIDATION_ERROR

    if eway_requestable.is_a?(Lr)
      _desc  = "Eway Bill #{self.api_process_type.try(:humanize)} for #{self.eway_bill_number}: "
      _desc += "#{is_validation_call? ? lr.humanize_eway_status(_status) : (res_obj.is_success ? "Success" : "Errored")} "
      _desc += ", #{res_obj.err_msg}" if !res_obj.is_success
      _desc += ", #{_msg}" if _msg.present?
    elsif eway_requestable.is_a?(SubManifest)
      manifest  = eway_requestable.manifest
      _desc     = "Eway Bill #{self.api_process_type.try(:humanize)} for #{manifest.number.to_s}-#{eway_requestable.number.to_s}: "
      _desc    += res_obj.is_success ? "Successful" : "#{res_obj.err_msg}"
    end

    EwayApi.transaction do
      self.update_attributes!(api_state:           STATE_PROCESSED,
                              response:            _response.to_s[0, 65535],
                              actual_distance:     res_obj.actual_distance.to_f,
                              filter_data_json:    res_obj.filter_data_json,
                              last_known_location: res_obj.last_known_location)
      if eway_requestable.is_a?(Lr)
        attrs = {eway_bill_status: _status}
        attrs[:eway_bill_expiry_date] = res_obj.expiry_date if res_obj.expiry_date.present?
        if is_validation_call?
          attrs[:ewb_owner_id]          = ewb_owner_id
          attrs[:ewb_owner_name]        = ewb_owner_name
        end

       if _ci_updatable_attrs.present?
         _ci_updatable_attrs.each do |_key, _value|
           attrs[_key.to_sym] = _value
         end
       end

        consignment_invoices.map do 
          |ci| ci.update_attributes!(attrs)
          ci.update_invoice_for_lr 
        end

        [lr, lr.outsourced_lr].compact.map{|lr| create_eway_general_event(lr, _desc)} if _desc.present?
      else
        consolidation_status  = res_obj.is_success ? CONSOLIDATION_SUCCESS : CONSOLIDATION_FAILURE
        consolidated_eway_num = res_obj.is_success ? res_obj.consolidated_eway_number : nil

        if res_obj.is_success
          eway_requestable.lrs.each do |_lr|
            _lr.consignment_invoice.each do |_ci|
              next unless _ci.send(:requires_eway_bill?)
              _ci.update_attributes!(consolidate_eway_bill_number: res_obj.consolidated_eway_number,
                                     eway_bill_expiry_date: res_obj.expiry_date_hash[_ci.eway_bill_number.to_s])
            end
          end
        end
        eway_requestable.update_attributes!(consolidated_eway_bill_number: consolidated_eway_num,
                                            consolidated_eway_bill_status: consolidation_status)
        create_eway_general_event(eway_requestable.manifest, _desc)
      end
    end
  end

  def get_transporter_details(gst_no, _name)
    return [nil, nil] if gst_no.blank? && _name.blank?

    actual_lr = lr.outsourced? ? lr.outsourced_lr : lr
    proc_chs  = actual_lr.is_a?(Lr) ? actual_lr.procurement_challans : nil
    proc_sps  = [lr.service_provider, proc_chs&.map(&:service_provider)].compact.flatten

    sp_id, sp_name = nil
    proc_sps.each do |proc_sp|
      if (eway_impl_klass.respond_to?(:does_gstn_match_from_configured_file?) && eway_impl_klass.does_gstn_match_from_configured_file?(gst_no, proc_sp.try(:id))) || (proc_sp.name == _name || proc_sp.facilities.detect{|f| f.gst_no == gst_no }.present?)
        sp_id, sp_name = [proc_sp.id,  proc_sp.name]
        break;
      end
    end
    return [sp_id, sp_name]
  end

  def handling_blank_eway_number
    put_on_eway_verification_hold
    create_eway_general_event(lr, desc="Verification Pending: Eway number is blank for invoice #{invoice_number}")
    self.update_attributes!(api_state: STATE_ERROR, response: "Error: Eway Bill Number not entered")
  end

  def create_eway_general_event(obj, _desc)
    obj.create_general_event({description: "#{_desc}"})
  end

  def put_on_eway_verification_hold(remarks=nil)
    lr.put_on_eway_verification_hold(remarks) unless TranstechHelper.operational_parameter_for(lr.shipx_customer.try(:id), :skip_eway_validation_hold) || lr.consignment_holds.map(&:hold_type).include?(ConsignmentHold::EWAY_VALIDATION_HOLD)
  end

  def is_eway_bill_valid_against_invoice?(response)
    return true unless [API_TYPE_VALIDATE].include?(api_process_type)
    #invoice_number.to_s.gsub(/[\s,.\*\/\+\-_]/,"").try(:downcase) == response.invoice_number.to_s.gsub(/[\s,.\*\/\+\-_]/,"").try(:downcase)
    invoice_number.to_s == response.invoice_number.to_s 
  end

  private

  def consignment_invoices
    return @consignment_invoices unless @consignment_invoices.nil?
    return nil unless lr.present?
    query = lr.consignment_invoice.
               where(eway_bill_number: eway_bill_number)

    query = invoice_number.present? ? query.where(invoice_number: invoice_number) : query.where(invoice_number: [nil, ''])
    @consignment_invoice = query.reject(&:closed_for_eway_bill_processing?)
  end

  def presence_of_requestable_id
    errors.add(:base, "EwayApi Should belong to either Lr/SubManifest") unless lr_id.present? || sub_manifest_id.present?
  end
end

# == Schema Information
#
# Table name: eway_apis
#
#  id                  :integer          not null, primary key
#  lr_id               :integer
#  invoice_number      :string(255)
#  eway_bill_number    :string(255)
#  api_state           :string(255)      default("unprocessed")
#  response            :text
#  creator_id          :integer
#  updater_id          :integer
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  api_process_type    :string(255)
#  actual_distance     :decimal(12, 3)
#  sub_manifest_id     :integer
#  filter_data_json    :text
#  last_known_location :string(255)
#  is_completed        :boolean          default(FALSE)
#
