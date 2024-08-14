class Ct::Settings::TaskCalendarsController < Ct::BaseController
  # filter_access_to :all

  before_filter :find_task_calendar, only: [:edit, :update, :destroy]

  def new
    @task_calendar = Ct::TaskCalendar.new
  end

  def edit
  end

  def create
    @task_calendar = Ct::TaskCalendar.new(params[:task_calendar])

    if @task_calendar.save
      flash[:success] = 'Task calendar saved'
      redirect_to ct_settings_task_types_path
    else
      render action: "new"
    end
  end

  def update
    if @task_calendar.update_attributes(params[:task_calendar])
      flash[:success] = 'Task calendar updated'
      redirect_to ct_settings_task_types_path
    else
      render action: "edit"
    end
  end

  def destroy
    @task_calendar.deactivate!
    flash[:success] = 'Task calendar deleted'
    redirect_to ct_settings_task_types_path
  end

  protected

  def find_task_calendar
    @task_calendar = Ct::TaskCalendar.find(params[:id])
  end
end
