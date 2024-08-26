class ProvisionDetailsController < DesktopController
  before_action :only => [:index, :show, :get_all_events, :edit, :update]  {|c| c.authorize_filter(nil, skip_check=true)} #Log the entry & skip_check
  before_action :get_provision_detail, :only   => [:show, :get_all_events, :edit, :update, :provision_retrigger, :provision_close]
  def index
    @transport_order = TransportOrder.find_by_id(params[:transport_order])
  	if(params[:type] == "Revenue")
  		@provision_details= @transport_order.revenue_provision_details.order("created_at DESC")
  	else
  		@provision_details= @transport_order.cost_provision_details.order("created_at DESC")
  	end
  end

  def show
  	@charges = @provision_detail.charges
  end

  def get_provision_detail
    @provision_detail = ProvisionDetail.find(params[:id])
  end
  
  # GET /provision_details/:id/get_all_events
  def get_all_events
    @events = @provision_detail.events.order("created_at DESC")
    respond_to do |format|
      format.js
    end
  end

  def edit
    render_facebox_block
  end

  def update
    if @provision_detail.update_attributes(params[:provision_detail])
      @provision_detail.generate_provision_detail_event!({event_type: Event::UPDATED, description: "Fields are updated manually"})
      flash[:notice] = 'Provision Detail was successfully updated.'
      redirect_to provision_detail_path(@provision_detail)
    else
      flash[:error] = "Update failed"
      render :action => 'edit'
    end
  end

  def provision_retrigger
    if(@provision_detail.retrigger!)
      flash[:notice] = 'Successfully Retriggered.'
      redirect_to provision_detail_path(@provision_detail)
    else
      flash[:error] = "Retrigger failed"
      redirect_to provision_detail_path(@provision_detail)
    end
  end

  def provision_close
    if(@provision_detail.close!)
      flash[:notice] = 'Successfully closed.'
      redirect_to provision_detail_path(@provision_detail)
    else
      flash[:error] = "Provision Close failed"
      redirect_to provision_detail_path(@provision_detail)
    end
  end

end
