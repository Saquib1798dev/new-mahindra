class CalendarsController < DesktopController
	before_filter :login_required

	def index
    @calendars = current_company.calendars.order('updated_at DESC')
  end
  
  def show
    @calendar = current_company.calendars.find_by_id(params[:id])
  end
  
  def new
    @calendar = current_company.calendars.new
  end
  
  def create
    @calendar = current_company.calendars.new(params[:calendar])
    if @calendar.save
      flash[:notice] = "Successfully added Calendar."
      redirect_to calendars_path
    else
      render :action => 'new'
    end
  end
  
  def edit
    @calendar = current_company.calendars.find_by_id(params[:id])
  end
  
  def update
  	@calendar = current_company.calendars.find_by_id(params[:id])
    if @calendar.update_attributes(params[:calendar])
      flash[:notice] = "Successfully updated Calendar."
      redirect_to calendars_path
    else
      render :action => 'edit'
    end
  end
  
  def destroy
  	@calendar = current_company.calendars.find_by_id(params[:id])
    if @calendar.destroy
    	flash[:notice] = "Successfully deleted Calendar."
    	redirect_to calendars_path
    end
  end

end