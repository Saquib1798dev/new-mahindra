class PrivilegeSubscriptionsController < DesktopController
  before_filter :management_login_required
  before_filter :get_company, :except => [:get_privilege_group_audits]
  before_filter :get_privilege_group, :except => [:new_privilege_group, :create_privilege_group]
  before_filter :set_second_level_menu_to_corporate_or_partner

  def multi_edit
    @privilege_subscriptions = @privilege_group.try(:build_privilege_subscriptions) || []
  end

  def multi_update
    privilege_subscription_params = params[:privilege_group]
    if @privilege_group && @privilege_group.update_privilege_subscriptions(privilege_subscription_params)
      flash[:notice] = "Successfully updated privilege."
      redirect_to multi_edit_privilege_subscriptions_path(:company_id => @company.id, :privilege_group_id => @privilege_group.id)
    else
      render :action => 'multi_edit'
    end
  end

  def update_subscription_table
    @privilege_subscriptions = @privilege_group.build_privilege_subscriptions
    respond_to do |format|
      format.js { render :layout => false }
    end
  end

  def new_privilege_group
    @privilege_group = @company.privilege_groups.build
    render_facebox_block
  end

  def create_privilege_group
    @privilege_group = @company.privilege_groups.new(params[:privilege_group])
    if @privilege_group.save
      redirect_to multi_edit_privilege_subscriptions_path(:company_id => @company.id, :privilege_group_id => @privilege_group.id)
    else
      render :action => "new_privilege_group"
    end
  end

  def delete_privilege_group
    if @privilege_group.destroy
      redirect_to multi_edit_privilege_subscriptions_path(:company_id => @company.id)
    else
      render :action => "multi_edit"
    end
  end

  def get_privilege_group_audits
    privilege_group_audits =  @privilege_group.audits.descending.limit(5)
    association_audits = @privilege_group.associated_audits
    @audits = (privilege_group_audits+association_audits).sort_by(&:created_at).reverse
    render_facebox_block
  end

  private

  def get_company
    company_id = params[:company_id]
    disallow_if_partner_is_shipx_primary_customer(company_id) unless current_company.tt?
    if current_company.tt?
      @company = Company.find(company_id)
      @is_partner = false
    elsif company_id != current_company.id.to_s
      @company = current_company.customers.find_by_id(company_id) || current_company.vendors.find_by_id(company_id)
      if @company.present?
        @partner = @company
        @is_partner = true
      elsif @company.blank? && company_id != current_company.id.to_s
        flash[:notice] = 'Sorry, this is not a valid url.'
        redirect_to_referer_or_default(dashboard_path)
      end
    else
      @company = current_company
      @is_partner = false
    end
    @is_sp = @company.is_a?(ServiceProvider)
  end

  def get_privilege_group
    if params[:nil].present? && params[:nil][:privilege_group_id].present?
      privilege_group_id = params[:nil][:privilege_group_id]
      @privilege_group = PrivilegeGroup.find(privilege_group_id)
    elsif params[:privilege_group_id].present?
      privilege_group_id = params[:privilege_group_id]
      @privilege_group = PrivilegeGroup.find(privilege_group_id)
    else
      @privilege_group = @company.privilege_groups.first
    end
  end

  def set_second_level_menu_to_corporate_or_partner
    @show_second_level_menu = true
    @selected_menu = "settings"
    if @is_partner 
      if @is_sp
        @selected_nav_link = "vendors"
      else
        @selected_nav_link = "customers"
      end
    else
      @selected_nav_link = "users"
    end
  end

end
