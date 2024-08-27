class Ct::Settings::AccountManagersController < Ct::BaseController
	 # filter_access_to :all
	 # before_filter :find_account_manager, only: [:show, :edit, :update, :destroy]

	  def index
	    @account_manager = current_user.employed_by.users
	  end

	  def reassign
	    @groups = Ct::Group.where(active: true, company_id: current_user.employed_by.id)
	    @account_managers_list = current_user.employed_by.users.ct_account_managers.map {|s| [s.name_and_privilege_group, s.id]}
	  end

	  def create

	    params[:account_manager_assignments].keys.each { |group_id|
	        account_manager_id = params[:account_manager_assignments][group_id]
	        if account_manager_id.present?
	          sup_assignment = Ct::Group.find_by_id(group_id)
	          sup_assignment.update_attribute(:account_manager_id, account_manager_id.try(:to_i))
	        else
	          sup_assignment = Ct::Group.find_by_id(group_id)
	          sup_assignment.update_attribute(:account_manager_id, nil) if sup_assignment.present?
	        end
	        sup_assignment.save
	    }
	    redirect_to ct_settings_account_managers_path
	  end
end
