class ActivitySlasController < ApplicationController
  before_filter :management_or_manage_permission
  before_filter :get_facility
  before_filter :find_activity_sla, only: [:show,:edit,:update,:destroy]
  
  def index
    @activity_slas = @facility.activity_slas
  end

  def new
    @activity_sla = @facility.activity_slas.build
  end

  def create
    @activity_sla = @facility.activity_slas.build(params[:activity_sla])
    begin
      @activity_sla.save!
      flash[:success] = "Successfully created"
      redirect_to activity_slas_path(:facility_id => @facility.id)
    rescue Exception => e
      flash[:error] = "#{e.to_s}"
      @list_of_activities = CategoryCode.list_with_name(ActivitySla::ACTIVITY, true, current_company.id)
      next_activities
      render "new" , facility_id: @facility.id
    end
  end

  def edit
    next_activities
  end

  def update
    begin 
      @activity_sla.update_attributes(params[:activity_sla])
      flash[:success] = "Successfully updated"
      redirect_to activity_slas_path(:facility_id => @facility.id)
    rescue Exception => e
      flash[:error] = "#{e}"
      redirect_to :back
    end
  end

  def show
  end

  def destroy
    if @activity_sla.destroy
      flash[:success] = "Successfully deleted"
      redirect_to activity_slas_path(:facility_id => @facility.id)
    else
      flash[:error] = "#{@activity_sla.errors.full_messages.join(',')}"
      redirect_to :back
    end
  end
  

  def next_activities
    _activity = params[:activity].presence || params[:activity_sla].try(:[], :activity).presence || @activity_sla.activity.presence
    _category_referece_1 = CategoryCode.where(category: ActivitySla::ACTIVITY, company_id: CategoryCode.category_code_companies(current_company.id), name: _activity).map(&:reference_1)
    @next_activities = CategoryCode.list_with_name_for_reference1(ActivitySla::ACTIVITY, true, current_company.id, _category_referece_1)
  end

  def next_activities_list
    next_activities
    render json: @next_activities
  end

  def get_facility
    f_id = params[:facility_id].presence || params[:activity_sla][:facility_id] 
    @facility = Facility.find(f_id)
    @list_of_activities = CategoryCode.list_with_name(ActivitySla::ACTIVITY, true, current_company.id)
    @partner = @facility.present? ? @facility.company : ServiceProvider.find_by_id(params[:company_id])
  end

  def find_activity_sla
    @activity_sla = @facility.activity_slas.find_by_id(params[:id])
  end
end
