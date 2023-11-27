class Ct::BaseController < DesktopController
  before_filter :set_menu_to_ct
  before_filter :set_user_for_audit

  protected

  def set_menu_to_ct
  	if params[:type]
	    @show_second_level_menu = true
	    @selected_nav_link = "service_provider"
  	else
    	@selected_menu = "ct"
  	end
  end

  def set_user_for_audit
    Ct::TaskAudit.current_user = current_user
  end
end
