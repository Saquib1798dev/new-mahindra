class ServicedStatesController < DesktopController
  before_filter :management_login_required
  before_filter :get_service_provider
  before_filter :get_serviced_state

  def edit
    render_facebox_block
  end

  def update
    if @serviced_state.update_attributes(params[:serviced_state])
      flash[:notice] = "Successfully updated state."
      redirect_to serviced_states_service_provider_path(@service_provider)
    else
      render :action => 'edit'
    end
  end

  def edit_calendar
    current_company.provided_service_options.map{|pso| @serviced_state.serviced_state_calendars.detect{|ssc| ssc.provided_service_option_id == pso.id} || @serviced_state.serviced_state_calendars.new(provided_service_option_id: pso.id)}
  end

  def update_calendar
    if @serviced_state.update_attributes(params[:serviced_state])
      flash[:notice] = "Successfully updated service state calendar."
      redirect_to serviced_states_service_provider_path(@service_provider)
    else
      render :action => 'edit_calendar'
    end
  end

  private

  def get_service_provider 
    @service_provider_id = params[:service_provider_id].try(:to_i) || current_company.id

    if (@service_provider_id == current_company.id) && (current_company.is_a?(ServiceProvider))
      @service_provider = current_company
      @vendor = false
    else
      @service_provider = current_company.vendors.find_by_id(@service_provider_id)
      @partner = @service_provider
      @vendor = true
    end
  end

  def get_serviced_state
    @serviced_state = @service_provider.serviced_states.find_by_id params[:id]
  end
end
