require 'shipx/consignment_import_helper'

class LrCancel < BaseImport
	### CONSIGNMENT CANCEL START ###
	FIELDS = {
    'lr_number'                 => {title: 'Lr Number', mandatory: false},
    'invoice_number'            => {title: 'Invoice Number', mandatory: false},
    'delivery_order_number'     => {title: 'Delivery Order Number', mandatory: false},
    'creator_id'   			      	=> {modifier: proc{|i,x,v| i.file_upload_user_id}},
		'reason_for_canceling'      => {title: 'Cancellation Reason', type: :string },
		'reason_for_canceling_additional_text'    => {title: 'Additional Information', type: :string }
  }

  CONFIG = { model: Lr, type: :transaction, custom_update_action: :bulk_upload_cancel_consignment }
	def bulk_upload_cancel_consignment(primary_hash, data_object, live_run)
		attrs = data_object[:header].except(:missing_value_fields)
    Rails.logger.info "bulk_upload_cancel_consignment attrs- #{attrs}"
		validate_presence_of_mandatory_fields(attrs)
		current_company_id = User.find_by_id(attrs['creator_id'])&.company&.id
    current_user = User.find_by_id(attrs['creator_id'])
    consignment = get_consignment_by_number(attrs, current_company_id) if attrs.present?
    Rails.logger.info "bulk_upload_cancel_consignment consignment:  #{consignment.inspect}"
    consignment = get_consignment_for_package(attrs, current_user) if consignment.blank? && attrs['lr_number'].present?
    raise APIError.new(message: "Unable to find Consignment", status: APIError::RecordInvalid, code: "API00001") if consignment.blank?
    cancel_consignment(consignment, attrs, current_user)
	end


  def get_consignment_by_number(params, current_company_id)
		return nil if params.values_at('lr_number', 'invoice_number', 'delivery_order_number').all?(&:blank?)
    conditions = {}
    lrs = nil
    # 1st priority: Check lr_number
    if params['lr_number'].present?
      conditions[:number] = params['lr_number']
      lrs = Lr.where(conditions)
      conditions.delete(:number)
    end
    # 2nd priority: Check invoice_number if lr_number is not sufficient
    if lrs.blank? && params['invoice_number'].present?
      conditions[:invoice_number] = params['invoice_number']
      lrs = Lr.where(conditions)
      conditions.delete(:invoice_number)
    end
    # 3rd priority: Check delivery_order_number if lr_number and invoice_number are not sufficient
    if lrs.blank? && params['delivery_order_number'].present?
      ci = ConsignmentInvoice.where(delivery_order_number: params['delivery_order_number'])
      lrs = [ci.first&.lr].compact if ci.present?
    end
    Rails.logger.info "bulk_upload_cancel_consignment lrs - #{lrs.inspect} current_company_id: #{current_company_id} "
    return nil if lrs.blank?
    Rails.logger.info "lrs #{lrs.inspect}"
    # Get the first `Lr` with matching service_provider_id or the first one if none match
    lrs = lrs.detect { |lr| lr.service_provider_id == current_company_id } || lrs.first
    Rails.logger.info "lrs 2 line #{lrs.inspect}"
    lrs
  end

  def get_consignment_for_package(params, current_user)
    current_company = current_user.try(:company)
    params['shipper_company_code'] = (params['shipper_company_code'].presence || params['shipper_code'])
    params['service_provider_company_code'] = (params['service_provider_company_code'].presence || params['service_provider_code'])
    return nil if params[:number].blank? || current_company.blank?
    if current_company.is_a?(Shipper)
      shipper         = current_company
      current_company = ConsignmentImportHelper.get_service_provider_company(params, shipper)
    else
      shipper = ConsignmentImportHelper.get_shipper_company(params, current_company)
    end
    service_provider = ConsignmentImportHelper.get_service_provider_company(params, shipper, current_company)
    service_provider = current_company if service_provider.blank? && current_company.is_a?(ServiceProvider)
    return nil if service_provider.blank?
    lrs = service_provider.lrs.where(number: params[:number])
    lrs = lrs.select{|lr| lr.original_shipper.try(:id) == shipper.try(:id)} if shipper.present?
    return lrs.size == 1 ? lrs.last : nil
  end

	def cancel_consignment(consignment, attrs, user)
	  cancel_attrs = get_attributes_for_cancel_consignment(consignment, attrs)
	  validate_for_cancel_consignment(consignment, cancel_attrs)
	  consignment.cancel!(cancel_attrs)
	end

  def get_attributes_for_cancel_consignment(consignment, attrs)
    cancel_attrs = {}
    Rails.logger.info "get_attributes_for_cancel_consignment- #{attrs}"
		#cancel_attrs['reason_for_canceling'] = attrs['reason_for_canceling'].present? && Lr.reason_for_canceling_list(consignment&.shipx_customer_id).detect{|reason| reason.first.downcase == attrs['reason_for_canceling'].downcase }.try(:last)
    reason_for_canceling = attrs['reason_for_canceling']
    if reason_for_canceling.present?
      reason = Lr.reason_for_canceling_list(consignment&.shipx_customer_id).detect do |r|
        r.first.downcase == reason_for_canceling.downcase
      end
      cancel_attrs['reason_for_canceling'] = reason&.last
    else
      cancel_attrs['reason_for_canceling'] = nil
    end
    Rails.logger.info "get_attributes_for_cancel_consignment bhartee attrs:#{attrs} cancel_attrs: #{cancel_attrs} reason: #{ Lr.reason_for_canceling_list(consignment&.shipx_customer_id).inspect}"
    cancel_attrs["transport_order_extension_attributes"] = {"reason_for_canceling_text" => attrs["reason_for_canceling"], "id" => consignment&.transport_order_extension.try(:id)}
    cancel_attrs['reason_for_canceling_additional_text'] = attrs['reason_for_canceling_additional_text'].presence
    cancel_attrs
  end

  def validate_for_cancel_consignment(consignment, cancel_attrs={})
    errors = []
    Rails.logger.info "validate_for_cancel_consignment- #{cancel_attrs}"
    unless cancel_attrs['reason_for_canceling'].nil?
      errors << 'Reason mandatory' if cancel_attrs['reason_for_canceling'].blank?
    end
    errors << "Can't cancel delivered consignment" if consignment&.delivered?
    errors << 'Not eligible for cancel' unless consignment&.cancelable?
    errors << 'Please close DEPS to cancel the LR.' if consignment&.deps_incidents.map(&:open?).any?
    raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid) if errors.count > 0
  end

  def validate_presence_of_mandatory_fields(attrs)
    if attrs['lr_number'].blank? && attrs['invoice_number'].blank? && attrs['delivery_order_number'].blank?
      raise APIError.new(message: "Unable to find Consignment", status: APIError::RecordInvalid)
    end
  end

end