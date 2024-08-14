class Ct::Settings::ShiftsController < Ct::BaseController
  # filter_access_to :all

  before_filter :find_shift, only: [:edit, :update, :destroy]

  def index
    @shifts = Ct::Shift.where(active: true, company_id: current_user.employed_by.id)
  end

  def new
    @shift = Ct::Shift.new
    @shift.build_calendar
  end

  def edit
  end

  def create
    @shift = Ct::Shift.new(params[:shift].merge({company_id: current_user.employed_by.id}))

    if @shift.save
      flash[:success] = 'Shift saved'
      redirect_to ct_settings_shifts_path
    else
      render action: "new"
    end
  end

  def update
    if @shift.update_attributes(params[:shift].merge({company_id: current_user.employed_by.id}))
      flash[:success] = 'Shift was updated'
      redirect_to ct_settings_shifts_path
    else
      render action: "edit"
    end
  end

  def destroy
    @shift.deactivate!
    flash[:success] = 'Shift deleted'
    redirect_to ct_settings_shifts_path
  end

  protected

  def find_shift
    @shift = Ct::Shift.where(company_id: current_user.employed_by.id).find(params[:id])
  end
end
