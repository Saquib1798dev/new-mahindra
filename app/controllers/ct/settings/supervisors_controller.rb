class Ct::Settings::SupervisorsController < Ct::BaseController
  # filter_access_to :all

  before_action :find_supervisor, only: [:show, :edit, :update, :destroy]

  def index
    @supervisors = current_user.employed_by.users.ct_supervisors
  end

  def reassign
    @shifts = Ct::Shift.where(active: true, company_id: current_user.employed_by.id)
    @groups = Ct::Group.where(active: true, company_id: current_user.employed_by.id)
    @supervisors_list = current_user.employed_by.users.ct_supervisors.map {|s| [s.name_and_privilege_group, s.id]}
  end

  def create
    params[:supervisor_assignments].keys.each { |shift_id|
      params[:supervisor_assignments][shift_id].keys.each { |group_id|
        supervisor_id = params[:supervisor_assignments][shift_id][group_id]
        if supervisor_id.present?
          sup_assignment = Ct::SupervisorAssignment.where(shift_id: shift_id, group_id: group_id).first ||
            Ct::SupervisorAssignment.create(shift_id: shift_id, group_id: group_id)
          sup_assignment.update_attribute(:user_id, supervisor_id)
        else
          sup_assignment = Ct::SupervisorAssignment.where(shift_id: shift_id, group_id: group_id)
          sup_assignment.destroy_all if sup_assignment.present?
        end
      }
    }

    redirect_to ct_settings_supervisors_path
  end
end
