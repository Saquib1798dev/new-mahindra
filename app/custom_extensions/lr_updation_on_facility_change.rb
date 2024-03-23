class LrUpdationOnFacilityChange
  USER_ID = 131058
  def update_lr_on_facility_change(params)
    return nil if params[:facility].blank?
    facility = params[:facility]
    if facility.changes["gst_no"]&.first.blank? && facility.changes["gst_no"]&.last.present? && facility.changes["tin"]&.first.blank? && facility.changes["tin"]&.last.present?
      #send_later(:update_facility_on_blank)
      lrs = facility.shipper_destination_lrs.where("state =? AND created_at  >= ? ", Lr::CREATED, facility.created_at).joins(:holds).readonly(false)
      lrs.each do |lr|
        facility_params = {}
        facility_params["lr"] = {}
        time = Time.now.to_s
        lr.consignment_holds.each_with_index do |hold, index|
           facility_params["lr"]["holds_attributes"] = {index.to_s =>{"added"=>"false", "_destroy"=>"true", "hold_type"=>"To-Pay", "reason_code_id"=>"2664", "date_and_time"=> time, "remarks"=> "Auto Removed by System", id: hold.id}}
        end
        lr.current_user_id = USER_ID
        lr.hold_status_updatation(HashWithIndifferentAccess.new(facility_params))
      end
     elsif facility.changes["gst_no"]&.first.present? && facility.changes["gst_no"]&.last.blank? && facility.changes["tin"]&.first.present? && facility.changes["tin"]&.last.blank?
       #send_later(:update_facility_on_gst)
       facility.shipper_destination_lrs.where("state =? AND created_at  >= ? AND  payment_mode =? ", Lr::CREATED, facility.created_at,"TO_PAY").select{ |fc| fc.holds.blank? }.each_slice(100) do |lrs|
       lrs.each do |lr|
         facility_params = {}
         facility_params["lr"] = {}
         time = Time.now.to_s
         facility_params["lr"]["holds_attributes"] = {"0" =>{"added"=>"true", "_destroy"=>"false", "hold_type"=>ConsignmentHold::TO_PAY_HOLD, "reason_code_id"=>"2664", "date_and_time"=> time, "remarks"=>"Missing Pan and GSTN for To_Pay Customer" }}
         lr.current_user_id = USER_ID
         lr.hold_status_updatation(HashWithIndifferentAccess.new(facility_params))
       end
       end
     end
 end

 def update_facility_on_blank
    lr_ids=facility.shipper_destination_lrs.where("state =? AND created_at  >= ? ", Lr::CREATED, facility.created_at).joins(:holds).pluck('transport_orders.id')
    Lr.where(id: lr_ids).find_in_batches(batch_size: 100) do |lrs|
      lrs.each do |lr|
        facility_params = {}
        facility_params["lr"] = {}
        time = Time.now.to_s
        lr.consignment_holds.each_with_index do |hold, index|
          facility_params["lr"]["holds_attributes"] = {index.to_s =>{"added"=>"false", "_destroy"=>"true", "hold_type"=>"To-Pay", "reason_code_id"=>"2664", "date_and_time"=> time, "remarks"=> "Auto Removed by System", id: hold.id}}
        end
        lr.current_user_id = USER_ID
        lr.hold_status_updatation(HashWithIndifferentAccess.new(facility_params))
      end
    end
 end

 def update_facility_on_gst
    lr_ids=facility.shipper_destination_lrs.where("state =? AND created_at  >= ? AND  payment_mode =? ", Lr::CREATED, facility.created_at,"TO_PAY").select{ |fc| fc.holds.blank? }.map(&:id)
    Lr.where(id: lr_ids).find_in_batches(batch_size: 100) do |lrs|
       lrs.each do |lr|
         facility_params = {}
         facility_params["lr"] = {}
         time = Time.now.to_s
         facility_params["lr"]["holds_attributes"] = {"0" =>{"added"=>"true", "_destroy"=>"false", "hold_type"=>ConsignmentHold::TO_PAY_HOLD, "reason_code_id"=>"2664", "date_and_time"=> time, "remarks"=>"Missing Pan and GSTN for To_Pay Customer" }}
         lr.current_user_id = USER_ID
         lr.hold_status_updatation(HashWithIndifferentAccess.new(facility_params))
       end
    end
 end
end
