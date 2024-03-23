class MllEwbValidation                                                                                                                                                          

  def validate_ewb_and_put_on_hold(params)
    eway_api       = params[:eway_api]
    res_obj        = params[:response]
    ewb_owner_id   = params[:ewb_owner_id]
    lr             = eway_api.eway_requestable
    ewb_owner_id = ewb_owner_id.presence || (lr.service_provider_id == 2 ? lr.service_provider_id : (lr.service_provider_id == 485033 ? 485033 : nil))
    owner_mismatch    = ewb_owner_id.to_i != lr.service_provider_id.to_i
    location_mismatch = eway_api.eway_impl_klass.validate_ewb_location(eway_api, eway_api.eway_req_company.try(:id), res_obj.transporter_gstno) unless owner_mismatch

    #_status  = (!eway_api.is_eway_bill_valid_against_invoice?(res_obj) || owner_mismatch || location_mismatch) ? EwayApi::EWAY_REQ_VALIDATION_ERROR : EwayApi::EWAY_REQ_VERIFIED
    _err_msg = case
               when !valid_invoice_number?(eway_api, res_obj)              then "Eway Bill Number doesn't belong to the invoice_number"
               when owner_mismatch                                         then "Owner GSTN mismatch"
               when location_mismatch                                      then "Location GSTN mismatch"
               end

    eway_api.put_on_eway_verification_hold(_err_msg) unless _err_msg.nil?
    #_err_msg = "Error: #{_err_msg}" if  _err_msg.present?
Rails.logger.info("CYGNET Eway Validation Extension: owner_id: #{ewb_owner_id} service_provider_id: #{lr.service_provider_id} error_msg: #{_err_msg} params: #{params}")
    return [_err_msg, updatable_attrs=nil]
  end

  def valid_invoice_number?(eway_api, res_obj)
    eway_api.is_eway_bill_valid_against_invoice?(res_obj) || valid_against_3rd_party_invoice?(eway_api, res_obj)
  end

  def valid_against_3rd_party_invoice?(eway_api, res_obj)
    lr = eway_api.lr
    return false if lr.blank?
    lr.additional_ref_data["is_third_party_invoice"].to_s.downcase == 'yes' &&
      lr.consignment_invoice.detect{|cl| cl.invoice_number == eway_api.invoice_number &&
                                 cl.eway_bill_number == eway_api.eway_bill_number &&
                                 cl.additional_ref_data["dealer_invoice_no"] == res_obj.invoice_number.to_s}.present?
  end

end

