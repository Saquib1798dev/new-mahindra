class VehicleRequestsController < DesktopController
#  before_action :set_menu_to_quotes
  before_action :set_mediator

  def index
  end

  def new
    @vehicle_request = VehicleRequest.new
  end


  def create
    @vehicle_request = VehicleRequest.new(params[:vehicle_request])

    if @vehicle_request.valid? && @vehicle_request.create_requests(@current_user)
      flash.now[:notice] = "Request(s) created successfully" 
      @vehicle_request = VehicleRequest.new
      render :action => 'new'
    else
      render :action => 'new'
    end
  end

  private 
  def set_mediator
    @mediator = current_company.is_mediator
  end

end
