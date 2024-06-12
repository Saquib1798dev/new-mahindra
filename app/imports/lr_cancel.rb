class LrCancel < BaseImport
	### CONSIGNMENT CANCEL START ###
	byebug
	FIELDS = {
    'lr_number'                   => {title: 'Lr Number', mandatory: true},
    'invoice_number'               => {title: 'Invoice Number', type: :integer },
   	'delivery_order_number'               => {title: 'Delivery Order Number', type: :integer },
   	'cancellation_reason'          => {title: 'Cancellation Reason', type: :integer },
   	'additional_information'       => {title: 'Additional Information', type: :integer }
  }

  CONFIG = {
    model: Lr,
    type: :transaction,
    destroy_method:   :cancel!,
    dbaction:      :delete
  }

  def cancel
    # attrs = params[:lr].presence || params[:consignment].presence || {}
    # consignment = get_consignment_by_id(attrs) if attrs.present?
    # consignment = get_consignment_for_package(attrs) if consignment.blank? && attrs[:number].present?
    # raise APIError.new(message: "Unable to find Consignment", status: APIError::RecordInvalid, code: "API00001") if consignment.blank?

    # if ConsignmentImportHelper.cancel_consignment(consignment, attrs, current_user)
    #   respond_to do |format|
    #     format.xml { render xml: consignment.to_xml(only: [:id], :methods => [:number, :status, :invoice_number] , root: 'consignment') }
    #     format.json { render json: consignment.to_json(only: [:id], :methods => [:number, :status, :invoice_number] , root: 'consignment') }
    #   end
    # else
    #   raise APIError.new(message: "Unable to Cancel Consignment", status: APIError::RecordInvalid, code: "API00001")
    # end
  end


# 	def cancel_consignment(consignment, attrs, user)
# 	  cancel_attrs = get_attributes_for_cancel_consignment(consignment, attrs)
# 	  validate_for_cancel_consignment(consignment, cancel_attrs)
# 	  consignment.cancel!(cancel_attrs)
# 	end

# 	def get_attributes_for_cancel_consignment(consignment, attrs)
# 		cancel_attrs = {}
# 		cancel_attrs['reason_for_canceling'] = attrs['reason_for_canceling'].present? && Lr.reason_for_canceling_list(consignment.shipx_customer_id).detect{|reason| reason.first.downcase == attrs['reason_for_canceling'].downcase }.try(:last)
# 		cancel_attrs["transport_order_extension_attributes"] = {"reason_for_canceling_text" => attrs["reason_for_canceling"], "id" => consignment.transport_order_extension.try(:id)}
# 		cancel_attrs['reason_for_canceling_additional_text'] = attrs['reason_for_canceling_additional_text'].presence
# 		cancel_attrs
  # end

# 	def validate_for_cancel_consignment(consignment, cancel_attrs={})
# 		errors = []
# 		errors << 'Reason mandatory' if cancel_attrs['reason_for_canceling'].blank?
# 		errors << "Can't cancel delivered consignment" if consignment.delivered?
# 		errors << 'Not eligible for cancel' unless consignment.cancelable?
# 		errors << 'Please close DEPS to cancel the LR.' if consignment.deps_incidents.map(&:open?).any?
# 		raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid) if errors.count > 0
  # end

	### CONSIGNMENT CANCEL END ###
end