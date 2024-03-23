class UpdateTopayLr
  def topay_lr_to_on_hold_on_update(params)
    if params[:lr].present? && params[:lr].is_to_pay_lr?
      return if params[:lr].hold_for_type("To-Pay")
      consignee_facility = params[:lr].consignee_address
      consignee_facility.reload if consignee_facility.respond_to?(:reload)
      if consignee_facility&.gst_no.blank? || consignee_facility&.tin.blank?
        facility_params = {}
        facility_params[:lr] = {}
        time = Time.now.to_s
        facility_params[:lr][:holds_attributes] = HashWithIndifferentAccess.new({"0"=>{"added"=>"true", "_destroy"=>"false", "hold_type"=> "To-Pay" , "reason_code_id"=>"", "date_and_time"=> time, "remarks"=>"Missing Pan and GSTN for To_Pay Customer"}})
        params[:lr].hold_status_updatation(facility_params)
      end
    end
  end

  def validate_dispatch(params)
    event = params[:event]
    return unless event.event_type == Event::DISPATCHED
    eventable = event.eventable
    return unless eventable.is_a?(Lr) || eventable.is_a?(Manifest)
    errors = []
    if eventable.is_a?(Lr)
      eventable = eventable.master_lr
      errors << "To-Pay: Blank/Invalid Consignee PAN/GST Number" if eventable.is_to_pay_lr? && eventable.hold_for_type("To-Pay")
    elsif eventable.is_a?(Manifest)
      eventable.lrs.each do |lr|
        lr = lr.master_lr
        errors << "To-Pay: Lr# #{lr.number} Blank/Invalid Consignee PAN/GST Number" if lr.is_to_pay_lr? && lr.hold_for_type("To-Pay")
      end
    end
    errors.map{|_err| (event.presence || eventable).errors.add(:base, _err) } if errors.compact.uniq.present?    
  end
end

