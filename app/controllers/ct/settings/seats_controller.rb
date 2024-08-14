class Ct::Settings::SeatsController < Ct::BaseController
  # filter_access_to :all

  def index
    @seats = Ct::Seat.where(company_id: current_user.employed_by.id).sort_by { |s| s.number.to_i }
    @shifts = Ct::Shift.where(active: true, company_id: current_user.employed_by.id)
    @shift = params[:shift_id].present? && Ct::Shift.where(company_id: current_user.employed_by.id).find(params[:shift_id]) || @shifts.first
    @groups = Ct::Group.where(active: true, company_id: current_user.employed_by.id)
  end

  def bulk_edit
    @seats = Ct::Seat.where(company_id: current_user.employed_by.id).sort_by { |s| s.number.to_i }
  end

  def create
    Ct::Seat.set_seat_numbers(current_user.employed_by, params[:seats])
    flash[:notice] = "Seat numbers saved"
    redirect_to ct_settings_seats_path
  end

  def assignment_by_shift
    @shift = Ct::Shift.where(company_id: current_user.employed_by.id).find(params[:shift_id])
    @groups = Ct::Group.where(active: true, company_id: current_user.employed_by.id)
  end

  def assignment_form
    @group = Ct::Group.where(company_id: current_user.employed_by.id).find(params[:group_id])
    @shift = Ct::Shift.where(company_id: current_user.employed_by.id).find(params[:shift_id])
    @all_seats = Ct::Seat.where(company_id: current_user.employed_by.id).map(&:number).sort_by(&:to_i) - Ct::SeatAssignment.where(shift_id: @shift.id).where("group_id != ?", @group.id).map(&:seat).compact.map(&:number)
    @assigned_seats = Ct::SeatAssignment.where(group_id: @group.id, shift_id: @shift.id).map(&:seat).compact.map(&:number)
  end

  def save_assignment
    @group = Ct::Group.where(company_id: current_user.employed_by.id).find(params[:group_id])
    @shift = Ct::Shift.where(company_id: current_user.employed_by.id).find(params[:shift_id])
    Ct::SeatAssignment.set_seat_assignments(@shift, @group, params[:seats] || [])
    flash[:notice] = "Seat assignment saved"
    redirect_to ct_settings_seats_path(shift_id: @shift.id)
  end
end
