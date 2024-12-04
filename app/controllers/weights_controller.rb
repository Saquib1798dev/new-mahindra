class WeightsController < DesktopController
  before_action :only => [:record, :update_weight]  {|c| c.authorize_filter([:edit_consignment_before_dispatch, :edit_consignment_after_dispatch])}
  before_action :get_transport_order, :only => [:record, :update_weight]

  def new
    @weight_record = VehicleWeightRecord.new(:is_gross_weight => true,
                                             :reported_by => current_user.name,
                                             :weight_time => Time.current)
    set_dummy_variables
  end

  def create
    @weight_record = VehicleWeightRecord.build_record(params[:vehicle_weight_record])
    if @weight_record.save
      flash[:notice] = "Successfully recorded weight."
      redirect_to transport_order_path
    else
      set_dummy_variables
      render :action => 'new'
    end
  end

  def record
    @weight_record = VehicleWeightRecord.new(:is_gross_weight => true,
                                             :transport_order_id => @transport_order.id,
                                             :reported_by => current_user.name,
                                             :vehicle_number => @transport_order.pickup_vehicle_number,
                                             :weight_time => Time.current)
    @weight_recorded_at_facilities = TransportOrder.possible_weight_recording_facilities(@transport_order.id, current_user)
    @transport_order.original_weight = @transport_order.weight
    @transport_order.original_volume = @transport_order.volume
    render :action => record_weight_view_for(@transport_order)
  end

  def update_weight
    update_weight = params[:update_weight] == 'true' ? true : false
    @weight_record = VehicleWeightRecord.build_record(params[:vehicle_weight_record])
    set_weight_updated_manually(params[:lr]) if update_weight
    set_volume_updated_manually(params[:lr]) if params[:lr].present?
    flag = update_weight ? @transport_order.update_attributes(params[:lr]) : @weight_record.save
    if flag
      flash[:notice] = "Successfully recorded weight."
      redirect_to redirect_path_after_record_weight(@transport_order)
    else
      @weight_recorded_at_facilities = TransportOrder.possible_weight_recording_facilities(@transport_order.id, current_user)
      render :action => record_weight_view_for(@transport_order)
    end
  end

  def update_transport_orders
    vehicle_number = params[:vehicle_number]
    weight_time    = (params[:weight_time].present? ? params[:weight_time] :
                      Time.current).to_date
    @transport_orders = TransportOrder.get_all_for_vehicle(vehicle_number, weight_time, current_user)
    @weight_recorded_at_facilities =
      TransportOrder.possible_weight_recording_facilities(@transport_orders.first.try(:transport_order_id), current_user)
    @recorded_weights = @transport_orders.first.try(:vehicle_weight_records) || []
    respond_to do |format|
      format.js { render :layout => false }
    end
  end

  def update_facilities
    transport_order_id = params[:vehicle_weight_record][:transport_order_id]
    @weight_recorded_at_facilities =
      TransportOrder.possible_weight_recording_facilities(transport_order_id,
                                                          current_user)
    @recorded_weights = TransportOrder.find_by_id(transport_order_id).try(:vehicle_weight_records) || []
    respond_to do |format|
      format.js { render :layout => false }
    end
  end

  def destroy
    @recorded_weight = VehicleWeightRecord.find(params[:id])
    respond_to do |format|
      if @recorded_weight.present? &&
        find_transport_order(@recorded_weight.transport_order_id).present? && @recorded_weight.destroy
          format.html { flash[:notice] = "Successfully cancelled the manifest."; redirect_to_referer_or_default(dashboard_path) }
          format.js
      else
        flash[:error] = "Sorry, could not delete the weight."
        format.html { redirect_to_referer_or_default(dashboard_path) }
        format.js { js_redirect_to(request.referer || dashboard_path) }
      end
    end
  end

  private

  def set_dummy_variables
    @transport_orders = TransportOrder.get_all_for_vehicle("", Time.current, current_user)
    @weight_recorded_at_facilities =
      TransportOrder.possible_weight_recording_facilities(nil, current_user)
    @recorded_weights = []
  end

  def transport_order_path
    transport_order = @weight_record.transport_order
    transport_order.is_a?(Lr) ? consignment_path(transport_order) :
      procurement_challan_path(transport_order.response_id, transport_order)
  end

  def get_transport_order
=begin
    if shipper? || mediator_for_atleast_one_company?
      @transport_order = current_user.find_shipper_consignment(params[:transport_order_id])
    end
=end
    @transport_order = find_transport_order(params[:transport_order_id])

    unless @transport_order
      flash[:notice] = "Sorry, no such consignment found"
      redirect_to_referer_or_default consignments_path
    end
  end

  def find_transport_order(id)
    current_user.find_consignment(id) || 
      current_company.challans_or_outgoing_lrs.find_by_id(id) || 
      current_company.incoming_challans.find_by_id(id)
  end

  def redirect_path_after_record_weight(transport_order)
    return params[:return_url] if params[:return_url].present?
    transport_order.is_a?(Lr) ? consignment_path(transport_order) : 
                      procurement_challan_path(transport_order.response, transport_order)
  end
  
  def record_weight_view_for(transport_order)
    transport_order.is_a?(Lr) ? 'record' : 'record_challan'
  end

  def set_weight_updated_manually(lr_hash)
    lr_hash[:weight_updated_manually] = 'true' if lr_hash.present? && lr_hash[:original_weight].to_f != lr_hash[:weight].to_f
  end

  def set_volume_updated_manually(lr_hash)
    @transport_order.set_volume_updated_manually_flag(true) if (lr_hash[:original_volume].present? && lr_hash[:volume].present? && lr_hash[:original_volume].to_f != lr_hash[:volume].to_f) ||  (@transport_order.volume_measure != params[:lr][:volume_measure])
  end

end
