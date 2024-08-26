class GatesController < DesktopController
   #before_action :management_login_required
   before_action :get_facility,              :only => [:index, :new, :create, :edit, :update, :destroy]
   before_action :get_gate,                  :only => [:edit, :update, :destroy]
 

  def index
    if @facility.present?
      @gates = @facility.try(:gates)
    else
      flash[:error] = "Facility not found."
      redirect_to (request.referer || dashboard_path)
    end
  end

  def new
    @gate = @facility.gates.new
    render_facebox_block
  end

  def edit
    render_facebox_block
  end
  
  def create
    @gate = @facility.gates.new(params[:gate])
    begin
      @gate.save!
      flash[:notice] = "Successfully created gate #{@gate.name}."
      redirect_to :action => "index", facility_id: @facility.id
    rescue Exception => e
      @gate = @facility.gates.new(params[:gate])
      flash[:error] = e.message
      render :action => "new", facility_id: @facility.id
    end
  end
  
  def update
    if @gate.update_attributes(params[:gate])
       redirect_to :action => "index", facility_id: @facility.id
    else
       render :action => "edit", facility_id: @facility.id
    end
  end
  
  def destroy
      begin
        @gate.destroy
        flash[:notice] = "Successfully destroyed gate."
      rescue ShipxException => e
        flash[:error] = e.message
      end
     redirect_to :action => "index", facility_id: @facility.id
  end

  private

  def get_facility
    @facility = current_user.employed_by.facilities.find(params[:facility_id]) if params[:facility_id].present?
  end

  def get_gate
    @gate = @facility.gates.find(params[:id])
  end
  
end
