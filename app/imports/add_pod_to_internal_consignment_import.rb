class AddPodToInternalConsignmentImport < BaseImport
  FIELDS = { 'number'              => {:mandatory=>true,:title=>'consignment',:primary=>true}
             

           }

  CONFIG = { model: InternalConsignmentPod, 
             type: :master, 
             custom_update_action: :find_consignment_and_add_pods_to_internal_consignment
           }  
           
  def find_consignment_and_add_pods_to_internal_consignment(primary_hash, data_object, live_run)
    attrs    = data_object[:header].except(:missing_value_fields).with_indifferent_access
    internal_consignment = TransportOrder.find_by_id(@file_uploader.try(:reference_id))
    number   = attrs["number"] 
    consignment = creator_company.find_deliverable_consignment_by_number(number) 
    raise APIError.new(message: "Invalid Consignment", status: APIError::RecordInvalid) if consignment.blank?
    consignment = consignment.outsourced_from_lr_id.present? ? consignment.outsourced_from_lr : consignment
    raise APIError.new(message: "Consignment is not configured for Physical POD") if !consignment.provided_service_option.physical_pod_required?
    raise APIError.new(message: "Consignment is not yet received.") if !consignment.pod.present? || consignment.pod.not_received?
    raise APIError.new(message: "POD for this Consignment is already dispatched/received by commercial/closed") if consignment.cannot_receive_pod?
    active_consignment_pod = InternalConsignmentPod.where(pod_id: consignment.pod.id).select{|pod| pod.lr.state == Lr::CREATED} if consignment.pod.present?
    raise APIError.new(message: "POD is already added to Consignment") if active_consignment_pod.present?
    internal_consignment.internal_consignment_pods.create(pod_id: consignment.pod.id)
  end

end
